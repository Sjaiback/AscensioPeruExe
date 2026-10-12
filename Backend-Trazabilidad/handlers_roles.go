package main

import (
	"net/http"
	"strconv"
)

func (a *App) hRolesList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT ro.codigo_rol, ro.descripcion, ro.nivel,
		COALESCE(c.nombre,'') AS cargo, COALESCE(a.nombre,'') AS area, ro.codigo_cargo, ro.codigo_area,
		(SELECT COUNT(*) FROM rol_responsabilidades rr WHERE rr.codigo_rol=ro.codigo_rol) AS n_resp,
		(SELECT COUNT(*) FROM rol_documentos rd WHERE rd.codigo_rol=ro.codigo_rol) AS n_docs
		FROM roles ro
		LEFT JOIN cargos c ON c.codigo_cargo=ro.codigo_cargo
		LEFT JOIN areas a ON a.codigo_area=ro.codigo_area`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE ro.codigo_rol LIKE ? OR c.nombre LIKE ? OR a.nombre LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b)
	}
	sqlStr += ` ORDER BY ro.codigo_rol`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/roles", "Nav": nav("/roles"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "roles_list", data)
}

// hRolNuevoForm muestra el formulario para "Agregar rol" con código autogenerado.
func (a *App) hRolNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextNumericCode(db, "roles", "codigo_rol", "ROL-")
	cargos, _ := opts(db, "SELECT codigo_cargo, nombre FROM cargos ORDER BY nombre")
	areas, _ := opts(db, "SELECT codigo_area, nombre FROM areas ORDER BY nombre")
	rolesOpc, _ := opts(db, `SELECT codigo_rol, codigo_rol FROM roles ORDER BY codigo_rol`)
	responsabilidades, _ := qAll(db, "SELECT id_responsabilidad, descripcion FROM responsabilidades ORDER BY id_responsabilidad")
	documentos, _ := qAll(db, "SELECT codigo_tipo_documento, nombre FROM tipos_documento_operativo ORDER BY codigo_tipo_documento")

	data := map[string]any{
		"Active": "/roles", "Nav": nav("/roles"), "Codigo": codigo,
		"Cargos": cargos, "Areas": areas, "RolesOpc": rolesOpc,
		"Responsabilidades": responsabilidades, "Documentos": documentos,
		"Mode": "nuevo", "R": map[string]any{},
		"RespSel": map[string]bool{}, "GenSel": map[string]bool{},
		"ValSel": map[string]bool{}, "SinDoc": false,
	}
	a.render(w, r, "rol_form", data)
}

func (a *App) hRolNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/roles", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo")
	if codigo == "" {
		codigo, _ = nextNumericCode(db, "roles", "codigo_rol", "ROL-")
	}
	cargo := f.Get("codigo_cargo")
	area := f.Get("codigo_area")
	if area == "" {
		// área por defecto en base al cargo
		_ = db.QueryRow(`SELECT codigo_area FROM roles WHERE codigo_cargo=? LIMIT 1`, cargo).Scan(&area)
		if area == "" {
			area = "OPR"
		}
	}
	nivel := f.Get("nivel")
	if nivel == "" {
		nivel = "3"
	}
	reporta := f.Get("reporta_a_rol")
	if reporta == "" {
		reporta = "NULL"
	}

	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/roles", "Error: "+err.Error(), "danger")
		return
	}
	var reportaVal any
	if reporta == "NULL" || reporta == "" {
		reportaVal = nil
	} else {
		reportaVal = reporta
	}
	_, err = tx.Exec(`INSERT INTO roles(codigo_rol,codigo_cargo,codigo_area,reporta_a_rol,nivel,descripcion) VALUES (?,?,?,?,?,?)`,
		codigo, cargo, area, reportaVal, nivel, f.Get("descripcion"))
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/roles/nuevo", "Error al guardar rol: "+err.Error(), "danger")
		return
	}

	// Responsabilidades clave (checkboxes)
	if err := addRoleCatalogEntries(tx, f); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/roles/nuevo", "No se pudieron guardar los elementos del rol: "+err.Error(), "danger")
		return
	}
	resps := f["responsabilidades"]
	for _, rid := range resps {
		if rid == "" {
			continue
		}
		if _, err := tx.Exec(`INSERT OR IGNORE INTO rol_responsabilidades(codigo_rol,id_responsabilidad) VALUES (?,?)`, codigo, rid); err != nil {
			tx.Rollback()
			redirectMsg(w, r, "/roles/nuevo", "Error en responsabilidades: "+err.Error(), "danger")
			return
		}
	}

	// Documentos que GENERA
	genDocs := f["genera"]
	for _, doc := range genDocs {
		if doc == "" {
			continue
		}
		if _, err := tx.Exec(`INSERT OR IGNORE INTO rol_documentos(codigo_rol,codigo_tipo_documento,accion) VALUES (?,?,?)`, codigo, doc, "GENERA"); err != nil {
			tx.Rollback()
			redirectMsg(w, r, "/roles/nuevo", "Error en documentos: "+err.Error(), "danger")
			return
		}
	}

	// Documentos que VALIDA (si no marcó "sin documento")
	validaDocs := f["valida"]
	sinDoc := f.Get("sin_documento") == "1"
	if !sinDoc {
		for _, doc := range validaDocs {
			if doc == "" {
				continue
			}
			if _, err := tx.Exec(`INSERT OR IGNORE INTO rol_documentos(codigo_rol,codigo_tipo_documento,accion) VALUES (?,?,?)`, codigo, doc, "VALIDA"); err != nil {
				tx.Rollback()
				redirectMsg(w, r, "/roles/nuevo", "Error en documentos: "+err.Error(), "danger")
				return
			}
		}
	}

	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/roles", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/roles/"+codigo, "Rol creado correctamente", "success")
}

func (a *App) hRolDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT ro.*, COALESCE(c.nombre,'') AS cargo_nombre,
		COALESCE(a.nombre,'') AS area_nombre, COALESCE(ro.reporta_a_rol,'') AS reporta_a_rol,
		COALESCE((SELECT descripcion FROM roles r2 WHERE r2.codigo_rol=ro.reporta_a_rol),'') AS reporta_desc
		FROM roles ro
		LEFT JOIN cargos c ON c.codigo_cargo=ro.codigo_cargo
		LEFT JOIN areas a ON a.codigo_area=ro.codigo_area
		WHERE ro.codigo_rol=?`, id)
	if err != nil {
		redirectMsg(w, r, "/roles", "Rol no encontrado", "danger")
		return
	}
	resps, _ := qAll(db, `SELECT rr.id_responsabilidad, re.descripcion FROM rol_responsabilidades rr
		JOIN responsabilidades re ON re.id_responsabilidad=rr.id_responsabilidad WHERE rr.codigo_rol=?`, id)
	docs, _ := qAll(db, `SELECT rd.codigo_tipo_documento, td.nombre, rd.accion FROM rol_documentos rd
		JOIN tipos_documento_operativo td ON td.codigo_tipo_documento=rd.codigo_tipo_documento WHERE rd.codigo_rol=? ORDER BY rd.accion`, id)
	asignados, _ := qAll(db, `SELECT tr.codigo_trabajador, t.nombres||' '||t.apellidos AS nombre, tr.fecha_desde, tr.es_principal
		FROM trabajador_roles tr JOIN trabajadores t ON t.codigo_trabajador=tr.codigo_trabajador
		WHERE tr.codigo_rol=? ORDER BY tr.fecha_desde DESC`, id)
	reemplazos, _ := qAll(db, `SELECT rrr.codigo_trabajador_reemplazo, t.nombres||' '||t.apellidos AS nombre, rrr.prioridad
		FROM rol_reemplazos rrr JOIN trabajadores t ON t.codigo_trabajador=rrr.codigo_trabajador_reemplazo WHERE rrr.codigo_rol=?`, id)

	data := map[string]any{
		"Active": "/roles", "Nav": nav("/roles"), "R": row,
		"Resps": resps, "Docs": docs, "Asignados": asignados, "Reemplazos": reemplazos,
	}
	a.render(w, r, "rol_detail", data)
}

func (a *App) hRolEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM roles WHERE codigo_rol=?", id)
	if err != nil {
		redirectMsg(w, r, "/roles", "Rol no encontrado", "danger")
		return
	}
	cargos, _ := opts(db, "SELECT codigo_cargo, nombre FROM cargos ORDER BY nombre")
	areas, _ := opts(db, "SELECT codigo_area, nombre FROM areas ORDER BY nombre")
	rolesOpc, _ := opts(db, `SELECT codigo_rol, codigo_rol FROM roles ORDER BY codigo_rol`)
	responsabilidades, _ := qAll(db, "SELECT id_responsabilidad, descripcion FROM responsabilidades ORDER BY id_responsabilidad")
	documentos, _ := qAll(db, "SELECT codigo_tipo_documento, nombre FROM tipos_documento_operativo ORDER BY codigo_tipo_documento")

	// marcar seleccionados
	respSel := map[string]bool{}
	if rr, e := qAll(db, "SELECT id_responsabilidad FROM rol_responsabilidades WHERE codigo_rol=?", id); e == nil {
		for _, x := range rr {
			respSel[strVal(x["id_responsabilidad"])] = true
		}
	}
	genSel := map[string]bool{}
	valSel := map[string]bool{}
	if dd, e := qAll(db, "SELECT codigo_tipo_documento, accion FROM rol_documentos WHERE codigo_rol=?", id); e == nil {
		for _, x := range dd {
			if strVal(x["accion"]) == "GENERA" {
				genSel[strVal(x["codigo_tipo_documento"])] = true
			} else {
				valSel[strVal(x["codigo_tipo_documento"])] = true
			}
		}
	}

	data := map[string]any{
		"Active": "/roles", "Nav": nav("/roles"), "R": row,
		"Cargos": cargos, "Areas": areas, "RolesOpc": rolesOpc,
		"Responsabilidades": responsabilidades, "Documentos": documentos,
		"RespSel": respSel, "GenSel": genSel, "ValSel": valSel,
		"SinDoc": len(valSel) == 0, "Mode": "editar",
	}
	a.render(w, r, "rol_form", data)
}

func (a *App) hRolEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/roles", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	nivel := f.Get("nivel")
	if nivel == "" {
		nivel = "3"
	}
	reporta := f.Get("reporta_a_rol")
	var reportaVal any
	if reporta == "" {
		reportaVal = nil
	} else {
		reportaVal = reporta
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/roles", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`UPDATE roles SET codigo_cargo=?, codigo_area=?, reporta_a_rol=?, nivel=?, descripcion=? WHERE codigo_rol=?`,
		f.Get("codigo_cargo"), f.Get("codigo_area"), reportaVal, nivel, f.Get("descripcion"), id)
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/roles/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}

	// reemplazar responsabilidades
	if err := addRoleCatalogEntries(tx, f); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/roles/"+id+"/editar", "No se pudieron guardar los elementos del rol: "+err.Error(), "danger")
		return
	}
	tx.Exec(`DELETE FROM rol_responsabilidades WHERE codigo_rol=?`, id)
	for _, rid := range f["responsabilidades"] {
		if rid == "" {
			continue
		}
		if _, err := tx.Exec(`INSERT OR IGNORE INTO rol_responsabilidades(codigo_rol,id_responsabilidad) VALUES (?,?)`, id, rid); err != nil {
			tx.Rollback()
			redirectMsg(w, r, "/roles/"+id+"/editar", "Error: "+err.Error(), "danger")
			return
		}
	}
	// reemplazar documentos
	tx.Exec(`DELETE FROM rol_documentos WHERE codigo_rol=?`, id)
	for _, doc := range f["genera"] {
		if doc == "" {
			continue
		}
		if _, err := tx.Exec(`INSERT OR IGNORE INTO rol_documentos(codigo_rol,codigo_tipo_documento,accion) VALUES (?,?,?)`, id, doc, "GENERA"); err != nil {
			tx.Rollback()
			redirectMsg(w, r, "/roles/"+id+"/editar", "Error: "+err.Error(), "danger")
			return
		}
	}
	sinDoc := f.Get("sin_documento") == "1"
	if !sinDoc {
		for _, doc := range f["valida"] {
			if doc == "" {
				continue
			}
			if _, err := tx.Exec(`INSERT OR IGNORE INTO rol_documentos(codigo_rol,codigo_tipo_documento,accion) VALUES (?,?,?)`, id, doc, "VALIDA"); err != nil {
				tx.Rollback()
				redirectMsg(w, r, "/roles/"+id+"/editar", "Error: "+err.Error(), "danger")
				return
			}
		}
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/roles", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/roles/"+id, "Rol actualizado", "success")
}

func (a *App) hRolDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var asignados int
	_ = db.QueryRow(`SELECT COUNT(*) FROM trabajador_roles WHERE codigo_rol=?`, id).Scan(&asignados)
	if asignados > 0 {
		redirectMsg(w, r, "/roles", "No se puede eliminar: rol está asignado a "+itoa(asignados)+" trabajador(es)", "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM rol_responsabilidades WHERE codigo_rol=?`, id)
		tx.Exec(`DELETE FROM rol_documentos WHERE codigo_rol=?`, id)
		_, err = tx.Exec(`DELETE FROM roles WHERE codigo_rol=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/roles", "Rol eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/roles", "No se pudo eliminar el rol: "+err.Error(), "danger")
}

func itoa(n int) string {
	return strconv.Itoa(n)
}
