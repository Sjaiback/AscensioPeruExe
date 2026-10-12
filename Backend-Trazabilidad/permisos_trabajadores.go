package main

import (
	"database/sql"
	"fmt"
	"net/http"
	"net/url"
	"strings"
	"time"
)

func validateWorkerPermission(f url.Values) error {
	for _, key := range []string{"tipo_permiso", "fecha_inicio", "fecha_fin", "estado", "motivo"} {
		f.Set(key, strings.TrimSpace(f.Get(key)))
	}
	switch f.Get("tipo_permiso") {
	case "PERSONAL", "SALUD", "ESTUDIOS", "FAMILIAR", "OTRO":
	default:
		return fmt.Errorf("Selecciona un tipo de permiso válido")
	}
	switch f.Get("estado") {
	case "SOLICITADO", "APROBADO", "RECHAZADO", "CANCELADO":
	default:
		return fmt.Errorf("Selecciona un estado válido")
	}
	start, err := time.Parse("2006-01-02T15:04", f.Get("fecha_inicio"))
	if err != nil {
		return fmt.Errorf("Indica la fecha y hora de inicio")
	}
	end, err := time.Parse("2006-01-02T15:04", f.Get("fecha_fin"))
	if err != nil {
		return fmt.Errorf("Indica la fecha y hora de fin")
	}
	if !end.After(start) {
		return fmt.Errorf("El fin del permiso debe ser posterior al inicio")
	}
	if len([]rune(f.Get("motivo"))) > 1000 {
		return fmt.Errorf("El motivo debe tener máximo 1000 caracteres")
	}
	return nil
}

func (a *App) renderWorkerPermission(w http.ResponseWriter, r *http.Request, f url.Values, message string) {
	worker, err := qOne(a.db, "SELECT codigo_trabajador,nombres,apellidos FROM trabajadores WHERE codigo_trabajador=?", r.PathValue("id"))
	if err != nil {
		if err == sql.ErrNoRows {
			http.NotFound(w, r)
		} else {
			http.Error(w, "No se pudo cargar el trabajador", 500)
		}
		return
	}
	a.render(w, r, "trabajador_permiso_form", map[string]any{
		"Active": "/trabajadores", "Nav": nav("/trabajadores"), "Worker": worker,
		"F": map[string]string{"tipo_permiso": f.Get("tipo_permiso"), "fecha_inicio": f.Get("fecha_inicio"), "fecha_fin": f.Get("fecha_fin"), "estado": f.Get("estado"), "motivo": f.Get("motivo")}, "FormError": message,
	})
}

func (a *App) hWorkerPermissionForm(w http.ResponseWriter, r *http.Request) {
	a.renderWorkerPermission(w, r, url.Values{"estado": {"SOLICITADO"}}, "")
}

func (a *App) hWorkerPermissionSave(w http.ResponseWriter, r *http.Request) {
	if err := r.ParseForm(); err != nil {
		http.Error(w, "Formulario no válido", 400)
		return
	}
	f := r.PostForm
	if err := validateWorkerPermission(f); err != nil {
		a.renderWorkerPermission(w, r, f, err.Error())
		return
	}
	// Insert only against an existing worker. The database generates the permission ID.
	result, err := a.db.Exec(`INSERT INTO permisos_laborales(codigo_trabajador,tipo_permiso,fecha_inicio,fecha_fin,motivo,estado)
 SELECT codigo_trabajador,?,?,?,?,? FROM trabajadores WHERE codigo_trabajador=?`,
		f.Get("tipo_permiso"), f.Get("fecha_inicio"), f.Get("fecha_fin"), f.Get("motivo"), f.Get("estado"), r.PathValue("id"))
	if err != nil {
		a.renderWorkerPermission(w, r, f, "No se pudo guardar el permiso. Intenta nuevamente")
		return
	}
	n, err := result.RowsAffected()
	if err != nil {
		http.Error(w, "No se pudo confirmar el registro", 500)
		return
	}
	if n == 0 {
		http.NotFound(w, r)
		return
	}
	redirectMsg(w, r, "/trabajadores/"+url.PathEscape(r.PathValue("id")), "Permiso laboral registrado", "success")
}
