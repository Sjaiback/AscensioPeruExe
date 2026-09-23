package main

import (
	"net/http"
	"strconv"
	"time"
)

func (a *App) hIncidentesList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT i.id_incidente, i.codigo_incidente, i.tipo_incidente, i.fecha_incidente,
		i.descripcion, i.accion_realizada, i.estado,
		COALESCE(t.nombres||' '||t.apellidos,'Sin asignar') AS responsable_nombre
		FROM reportes_incidentes i
		LEFT JOIN trabajadores t ON t.codigo_trabajador=i.responsable`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE i.codigo_incidente LIKE ? OR i.descripcion LIKE ? OR lower(i.estado) LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, "%"+lowerStr(buscar)+"%")
	}
	sqlStr += ` ORDER BY i.fecha_incidente DESC LIMIT 150`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/incidentes", "Nav": nav("/incidentes"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "incidentes_list", data)
}

// hIncidenteNuevoForm muestra el formulario: la fecha se llena automáticamente.
func (a *App) hIncidenteNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextNumericCode(db, "reportes_incidentes", "codigo_incidente", "INC-")
	now := time.Now().Format("2006-01-02 15:04:05")
	responsables, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	data := map[string]any{
		"Active": "/incidentes", "Nav": nav("/incidentes"),
		"Codigo": codigo, "Now": now, "Responsables": responsables, "Mode": "nuevo",
		"I": map[string]any{},
	}
	a.render(w, r, "incidente_form", data)
}

func (a *App) hIncidenteNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/incidentes", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo")
	if codigo == "" {
		codigo, _ = nextNumericCode(db, "reportes_incidentes", "codigo_incidente", "INC-")
	}
	fecha := f.Get("fecha_incidente")
	if fecha == "" {
		fecha = time.Now().Format("2006-01-02 15:04:05")
	}
	tipo := f.Get("tipo_incidente")
	if tipo == "" {
		tipo = "OBSERVADO"
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "OBSERVADO"
	}
	modulo := f.Get("modulo")
	if modulo == "" {
		modulo = "SEGURIDAD"
	}
	responsable := f.Get("responsable")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	_, err := db.Exec(`INSERT INTO reportes_incidentes(codigo_incidente, modulo, tipo_incidente, fecha_incidente, descripcion, accion_realizada, responsable, estado)
		VALUES (?,?,?,?,?,?,?,?)`,
		codigo, modulo, tipo, fecha, f.Get("descripcion"), f.Get("accion_realizada"), respVal, estado)
	if err != nil {
		redirectMsg(w, r, "/incidentes/nuevo", "Error al guardar: "+err.Error(), "danger")
		return
	}
	// obtener id autogenerado
	var id int64
	_ = db.QueryRow("SELECT id_incidente FROM reportes_incidentes WHERE codigo_incidente=?", codigo).Scan(&id)
	redirectMsg(w, r, "/incidentes/"+strconv.FormatInt(id, 10), "Incidente registrado correctamente", "success")
}

func (a *App) hIncidenteDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT i.*, COALESCE(t.nombres||' '||t.apellidos,'Sin asignar') AS responsable_nombre
		FROM reportes_incidentes i LEFT JOIN trabajadores t ON t.codigo_trabajador=i.responsable WHERE i.id_incidente=?`, id)
	if err != nil {
		redirectMsg(w, r, "/incidentes", "Incidente no encontrado", "danger")
		return
	}
	data := map[string]any{
		"Active": "/incidentes", "Nav": nav("/incidentes"), "I": row,
	}
	a.render(w, r, "incidente_detail", data)
}

func (a *App) hIncidenteEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM reportes_incidentes WHERE id_incidente=?", id)
	if err != nil {
		redirectMsg(w, r, "/incidentes", "Incidente no encontrado", "danger")
		return
	}
	responsables, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	data := map[string]any{
		"Active": "/incidentes", "Nav": nav("/incidentes"),
		"Responsables": responsables, "Mode": "editar", "I": row,
	}
	a.render(w, r, "incidente_form", data)
}

func (a *App) hIncidenteEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/incidentes", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	responsable := f.Get("responsable")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	_, err := db.Exec(`UPDATE reportes_incidentes SET modulo=?, tipo_incidente=?, fecha_incidente=?, descripcion=?, accion_realizada=?, responsable=?, estado=? WHERE id_incidente=?`,
		f.Get("modulo"), f.Get("tipo_incidente"), f.Get("fecha_incidente"), f.Get("descripcion"),
		f.Get("accion_realizada"), respVal, f.Get("estado"), id)
	if err != nil {
		redirectMsg(w, r, "/incidentes/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/incidentes/"+id, "Incidente actualizado", "success")
}

func (a *App) hIncidenteDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if _, err := db.Exec(`DELETE FROM reportes_incidentes WHERE id_incidente=?`, id); err != nil {
		redirectMsg(w, r, "/incidentes", "No se pudo eliminar: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/incidentes", "Incidente eliminado", "success")
}