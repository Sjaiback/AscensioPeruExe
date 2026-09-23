package main

import (
	"net/http"
	"net/url"
)

func (a *App) hTrabajadoresList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT t.codigo_trabajador, t.nombres, t.apellidos, t.tipo_vinculo,
		t.fecha_ingreso, t.estado_actual, t.correo_canal_interno,
		COALESCE(c.nombre,'') AS cargo
		FROM trabajadores t
		LEFT JOIN trabajador_roles tr ON tr.codigo_trabajador=t.codigo_trabajador AND tr.es_principal=1 AND tr.fecha_hasta IS NULL
		LEFT JOIN roles ro ON ro.codigo_rol=tr.codigo_rol
		LEFT JOIN cargos c ON c.codigo_cargo=ro.codigo_cargo`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE t.codigo_trabajador LIKE ? OR t.nombres LIKE ? OR t.apellidos LIKE ? OR lower(c.nombre) LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b, "%"+lowerStr(buscar)+"%")
	}
	sqlStr += ` ORDER BY t.codigo_trabajador LIMIT 100`

	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/trabajadores", "Nav": nav("/trabajadores"),
		"Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "trabajadores_list", data)
}

func lowerStr(s string) string {
	b := []byte(s)
	for i := range b {
		if b[i] >= 'A' && b[i] <= 'Z' {
			b[i] += 32
		}
	}
	return string(b)
}

// hTrabajadorNuevoForm muestra el formulario con código autogenerado y selección de cargo.
func (a *App) hTrabajadorNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, err := nextCode(db, "trabajadores", "codigo_trabajador", "TR-")
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	cargos, err := opts(db, "SELECT codigo_cargo, nombre FROM cargos ORDER BY nombre")
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/trabajadores", "Nav": nav("/trabajadores"),
		"Codigo": codigo, "Cargos": cargos, "Mode": "nuevo",
		"T": trabajador{},
	}
	a.render(w, r, "trabajador_form", data)
}

type trabajador struct {
	Codigo             string
	Nombres            string
	Apellidos          string
	TipoVinculo        string
	FechaIngreso       string
	EstadoActual       string
	CorreoCanalInterno string
	Cargo              string
	Rol                string
}

// hTrabajadorNuevoSave crea el trabajador y lo asigna al cargo/rol elegido.
func (a *App) hTrabajadorNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/trabajadores", "Error leyendo el formulario", "danger")
		return
	}
	f := r.PostForm

	codigo := f.Get("codigo")
	if codigo == "" {
		codigo, _ = nextCode(db, "trabajadores", "codigo_trabajador", "TR-")
	}
	estado := f.Get("estado_actual")
	if estado == "" {
		estado = "TRABAJA"
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/trabajadores", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`INSERT INTO trabajadores(codigo_trabajador, nombres, apellidos, tipo_vinculo, fecha_ingreso, estado_actual, correo_canal_interno)
		VALUES (?,?,?,?,?,?,?)`,
		codigo, f.Get("nombres"), f.Get("apellidos"), f.Get("tipo_vinculo"), f.Get("fecha_ingreso"), estado, f.Get("correo_canal_interno"))
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/trabajadores/nuevo", "Error al guardar: "+err.Error(), "danger")
		return
	}

	// Asignar rol según el cargo seleccionado
	cargo := f.Get("cargo")
	rol := f.Get("rol")
	if cargo != "" || rol != "" {
		if rol == "" {
			// buscar un rol que coincida con el cargo
			_ = tx.QueryRow(`SELECT codigo_rol FROM roles WHERE codigo_cargo=? LIMIT 1`, cargo).Scan(&rol)
			if rol == "" {
				// crear rol automáticamente para el cargo
				if cargo != "" {
					// obtener área del cargo, usar CARGO como base
					var area string
					_ = tx.QueryRow(`SELECT COALESCE((SELECT codigo_area FROM roles WHERE codigo_cargo=? LIMIT 1),'OPR')`, cargo).Scan(&area)
					nr, _ := nextNumericCode(db, "roles", "codigo_rol", "ROL-")
					rol = nr
					_, _ = tx.Exec(`INSERT INTO roles(codigo_rol,codigo_cargo,codigo_area,reporta_a_rol,nivel,descripcion) VALUES (?,?,?,NULL,3,?)`,
						rol, cargo, area, "Rol autogenerado")
				}
			}
		}
		if rol != "" {
			fecha := f.Get("fecha_ingreso")
			if fecha == "" {
				fecha = ""
			}
			_, err = tx.Exec(`INSERT INTO trabajador_roles(codigo_trabajador,codigo_rol,fecha_desde,fecha_hasta,es_principal) VALUES (?,?,?,NULL,1)`,
				codigo, rol, fecha)
			if err != nil {
				tx.Rollback()
				redirectMsg(w, r, "/trabajadores/nuevo", "Error al asignar rol: "+err.Error(), "danger")
				return
			}
		}
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/trabajadores", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/trabajadores/"+codigo, "Trabajador creado correctamente", "success")
}

func (a *App) hTrabajadorDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT t.*, COALESCE(c.nombre,'') AS cargo_nombre,
		COALESCE(a.nombre,'') AS area_nombre, tr.codigo_rol
		FROM trabajadores t
		LEFT JOIN trabajador_roles tr ON tr.codigo_trabajador=t.codigo_trabajador AND tr.es_principal=1 AND tr.fecha_hasta IS NULL
		LEFT JOIN roles ro ON ro.codigo_rol=tr.codigo_rol
		LEFT JOIN cargos c ON c.codigo_cargo=ro.codigo_cargo
		LEFT JOIN areas a ON a.codigo_area=ro.codigo_area
		WHERE t.codigo_trabajador=?`, id)
	if err != nil {
		redirectMsg(w, r, "/trabajadores", "Trabajador no encontrado", "danger")
		return
	}
	rolesHist := []map[string]any{}
	if r2, e := qAll(db, `SELECT tr.codigo_rol, ro.descripcion, tr.fecha_desde, tr.fecha_hasta, tr.es_principal,
			COALESCE(c.nombre,'') AS cargo
			FROM trabajador_roles tr
			LEFT JOIN roles ro ON ro.codigo_rol=tr.codigo_rol
			LEFT JOIN cargos c ON c.codigo_cargo=ro.codigo_cargo
			WHERE tr.codigo_trabajador=? ORDER BY tr.fecha_desde DESC`, id); e == nil {
		rolesHist = r2
	}
	asist, _ := qAll(db, `SELECT fecha, hora_entrada, hora_salida, estado, observaciones
		FROM asistencias WHERE codigo_trabajador=? ORDER BY fecha DESC LIMIT 15`, id)
	permisos, _ := qAll(db, `SELECT id_permiso, tipo_permiso, fecha_inicio, fecha_fin, motivo, estado
		FROM permisos_laborales WHERE codigo_trabajador=? ORDER BY fecha_inicio DESC LIMIT 10`, id)

	data := map[string]any{
		"Active": "/trabajadores", "Nav": nav("/trabajadores"),
		"R": row, "RolesHist": rolesHist, "Asistencias": asist, "Permisos": permisos,
	}
	a.render(w, r, "trabajador_detail", data)
}

func (a *App) hTrabajadorEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT t.*, (SELECT codigo_rol FROM trabajador_roles
		WHERE codigo_trabajador=t.codigo_trabajador AND es_principal=1 AND fecha_hasta IS NULL LIMIT 1) AS codigo_rol,
		(SELECT ro.codigo_cargo FROM trabajador_roles tr JOIN roles ro ON ro.codigo_rol=tr.codigo_rol
		 WHERE tr.codigo_trabajador=t.codigo_trabajador AND tr.es_principal=1 AND tr.fecha_hasta IS NULL LIMIT 1) AS cargo
		FROM trabajadores t WHERE t.codigo_trabajador=?`, id)
	if err != nil {
		redirectMsg(w, r, "/trabajadores", "Trabajador no encontrado", "danger")
		return
	}
	cargos, _ := opts(db, "SELECT codigo_cargo, nombre FROM cargos ORDER BY nombre")
	rolesOpc, _ := opts(db, `SELECT ro.codigo_rol, ro.codigo_rol||' - '||COALESCE(c.nombre,'') FROM roles ro
		LEFT JOIN cargos c ON c.codigo_cargo=ro.codigo_cargo ORDER BY ro.codigo_rol`)
	t := trabajador{
		Codigo: id, Nombres: strVal(row["nombres"]), Apellidos: strVal(row["apellidos"]),
		TipoVinculo: strVal(row["tipo_vinculo"]), FechaIngreso: dateFmt(row["fecha_ingreso"]),
		EstadoActual: strVal(row["estado_actual"]), CorreoCanalInterno: strVal(row["correo_canal_interno"]),
		Cargo: strVal(row["cargo"]), Rol: strVal(row["codigo_rol"]),
	}
	data := map[string]any{
		"Active": "/trabajadores", "Nav": nav("/trabajadores"),
		"T": t, "Cargos": cargos, "RolesOpc": rolesOpc, "Mode": "editar",
	}
	a.render(w, r, "trabajador_form", data)
}

func (a *App) hTrabajadorEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/trabajadores/"+id, "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	// campos vacios devuelven ""
	_, err := db.Exec(`UPDATE trabajadores SET nombres=?, apellidos=?, tipo_vinculo=?, fecha_ingreso=?, estado_actual=?, correo_canal_interno=? WHERE codigo_trabajador=?`,
		f.Get("nombres"), f.Get("apellidos"), f.Get("tipo_vinculo"), f.Get("fecha_ingreso"), f.Get("estado_actual"), f.Get("correo_canal_interno"), id)
	if err != nil {
		redirectMsg(w, r, "/trabajadores/"+id, "Error: "+err.Error(), "danger")
		return
	}
	// actualizar rol principal si cambió
	rol := f.Get("rol")
	if rol != "" {
		// desactivar principal actual
		db.Exec(`UPDATE trabajador_roles SET es_principal=0 WHERE codigo_trabajador=? AND es_principal=1 AND fecha_hasta IS NULL`, id)
		var exists int
		_ = db.QueryRow(`SELECT COUNT(*) FROM trabajador_roles WHERE codigo_trabajador=? AND codigo_rol=?`, id, rol).Scan(&exists)
		if exists == 0 {
			db.Exec(`INSERT INTO trabajador_roles(codigo_trabajador,codigo_rol,fecha_desde,fecha_hasta,es_principal) VALUES (?,?,date('now'),NULL,1)`, id, rol)
		} else {
			db.Exec(`UPDATE trabajador_roles SET es_principal=1 WHERE codigo_trabajador=? AND codigo_rol=?`, id, rol)
		}
	}
	redirectMsg(w, r, "/trabajadores/"+id, "Trabajador actualizado", "success")
}

func (a *App) hTrabajadorDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if _, err := db.Exec(`DELETE FROM trabajador_roles WHERE codigo_trabajador=?`, id); err != nil {
		redirectMsg(w, r, "/trabajadores", "No se pudo eliminar roles: "+err.Error(), "danger")
		return
	}
	if _, err := db.Exec(`DELETE FROM trabajadores WHERE codigo_trabajador=?`, id); err != nil {
		redirectMsg(w, r, "/trabajadores", "No se pudo eliminar: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/trabajadores", "Trabajador eliminado", "success")
}

// Útil para no perder referencia a net/url (evita imports sin uso si cambia algo)
var _ = url.Values{}