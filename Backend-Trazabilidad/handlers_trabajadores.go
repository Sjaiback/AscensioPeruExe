package main

import (
	"net/http"
	"time"
)

func (a *App) hTrabajadoresList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT t.codigo_trabajador, t.nombres, t.apellidos, t.tipo_vinculo,
		t.fecha_ingreso, t.estado_actual, t.correo_canal_interno,t.sueldo_mensual,t.moneda_sueldo,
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
	codigo, err := workerNextCode(a.db, "trabajadores", "codigo_trabajador", "TR-")
	if err != nil {
		http.Error(w, "No se pudo generar el código", 500)
		return
	}
	a.renderWorkerForm(w, r, trabajador{Codigo: codigo, TipoVinculo: "PLANILLA", EstadoActual: "TRABAJA", FechaIngreso: time.Now().Format("2006-01-02"), MonedaSueldo: "PEN"}, "nuevo", "")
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
	Area               string
	NuevoCargo         string
	SueldoMensual      string
	MonedaSueldo       string
}

// hTrabajadorNuevoSave crea el trabajador y lo asigna al cargo/rol elegido.
func (a *App) hTrabajadorNuevoSave(w http.ResponseWriter, r *http.Request) { a.saveWorker(w, r, true) }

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
	t := trabajador{
		Codigo: id, Nombres: strVal(row["nombres"]), Apellidos: strVal(row["apellidos"]),
		TipoVinculo: strVal(row["tipo_vinculo"]), FechaIngreso: dateFmt(row["fecha_ingreso"]),
		EstadoActual: strVal(row["estado_actual"]), CorreoCanalInterno: strVal(row["correo_canal_interno"]),
		Cargo: strVal(row["cargo"]), Rol: strVal(row["codigo_rol"]),
		SueldoMensual: strVal(row["sueldo_mensual"]), MonedaSueldo: strVal(row["moneda_sueldo"]),
	}
	a.renderWorkerForm(w, r, t, "editar", "")
}

func (a *App) hTrabajadorEditSave(w http.ResponseWriter, r *http.Request) { a.saveWorker(w, r, false) }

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
