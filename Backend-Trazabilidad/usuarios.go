package main

import (
	"net/http"
	"regexp"
	"strings"

	"golang.org/x/crypto/bcrypt"
)

// Los usuarios del ERP se gestionan desde el propio sistema: sin esto los roles
// serían solo datos y cualquiera tendría que tocar SQL para dar acceso.
var erpUserPattern = regexp.MustCompile(`^[a-z0-9._-]{3,32}$`)

var erpValidRoles = map[string]string{
	"admin":    "Administrador",
	"operador": "Operador",
	"consulta": "Solo consulta",
}

func (a *App) usuariosView(r *http.Request, formError string) (map[string]any, error) {
	rows, err := a.db.Query(`SELECT usuario, nombre, rol, activo, to_char(creado_el,'YYYY-MM-DD') AS creado FROM erp_usuarios ORDER BY usuario`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	items := []map[string]any{}
	for rows.Next() {
		var user, name, role, created string
		var active bool
		if err = rows.Scan(&user, &name, &role, &active, &created); err != nil {
			return nil, err
		}
		items = append(items, map[string]any{"usuario": user, "nombre": name, "rol": erpRoleLabel(role), "activo": active, "creado": created})
	}
	if err = rows.Err(); err != nil {
		return nil, err
	}
	return map[string]any{
		"Nav": nav("/usuarios"), "Active": "/usuarios",
		"Usuarios": items, "Roles": erpValidRoles, "FormError": formError,
		"Current": currentERPUser(r),
	}, nil
}

func (a *App) hUsuariosList(w http.ResponseWriter, r *http.Request) {
	data, err := a.usuariosView(r, "")
	if err != nil {
		http.Error(w, "No se pudieron cargar los usuarios.", http.StatusInternalServerError)
		return
	}
	a.render(w, r, "usuarios_list", data)
}

func (a *App) hUsuarioNuevo(w http.ResponseWriter, r *http.Request) {
	render := func(message string) {
		data, err := a.usuariosView(r, message)
		if err != nil {
			http.Error(w, "No se pudieron cargar los usuarios.", http.StatusInternalServerError)
			return
		}
		w.WriteHeader(http.StatusUnprocessableEntity)
		a.render(w, r, "usuarios_list", data)
	}
	user := strings.ToLower(strings.TrimSpace(r.FormValue("usuario")))
	name := strings.TrimSpace(r.FormValue("nombre"))
	role := strings.TrimSpace(r.FormValue("rol"))
	password := r.FormValue("contrasena")
	if !erpUserPattern.MatchString(user) {
		render("El usuario debe tener 3–32 caracteres: minúsculas, números, punto, guion o guion bajo.")
		return
	}
	if name == "" || len(name) > 120 {
		render("Indica el nombre de la persona.")
		return
	}
	if _, ok := erpValidRoles[role]; !ok {
		render("Selecciona un rol válido.")
		return
	}
	if len(password) < 10 {
		render("La contraseña debe tener al menos 10 caracteres.")
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		render("No se pudo crear el usuario.")
		return
	}
	if _, err = a.db.Exec(`INSERT INTO erp_usuarios(usuario,nombre,rol,password_hash) VALUES(?,?,?,?)`,
		user, name, role, string(hash)); err != nil {
		render("Ese usuario ya existe o los datos no son válidos.")
		return
	}
	redirectMsg(w, r, "/usuarios", "Usuario "+user+" creado.", "success")
}

func (a *App) hUsuarioEstado(w http.ResponseWriter, r *http.Request) {
	user := strings.ToLower(strings.TrimSpace(r.PathValue("usuario")))
	if user == "" {
		redirectMsg(w, r, "/usuarios", "Usuario inválido.", "danger")
		return
	}
	if user == currentERPUser(r) {
		redirectMsg(w, r, "/usuarios", "No puedes desactivar tu propia cuenta.", "warning")
		return
	}
	result, err := a.db.Exec(`UPDATE erp_usuarios SET activo = NOT activo, actualizado_el=now() WHERE usuario=?`, user)
	if err != nil {
		redirectMsg(w, r, "/usuarios", "No se pudo cambiar el estado.", "danger")
		return
	}
	if n, _ := result.RowsAffected(); n == 0 {
		redirectMsg(w, r, "/usuarios", "El usuario no existe.", "warning")
		return
	}
	redirectMsg(w, r, "/usuarios", "Estado de "+user+" actualizado.", "success")
}

func (a *App) hUsuarioClave(w http.ResponseWriter, r *http.Request) {
	user := strings.ToLower(strings.TrimSpace(r.PathValue("usuario")))
	password := r.FormValue("contrasena")
	if user == "" || len(password) < 10 {
		redirectMsg(w, r, "/usuarios", "La contraseña debe tener al menos 10 caracteres.", "warning")
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		redirectMsg(w, r, "/usuarios", "No se pudo actualizar la contraseña.", "danger")
		return
	}
	result, err := a.db.Exec(`UPDATE erp_usuarios SET password_hash=?, actualizado_el=now() WHERE usuario=?`, string(hash), user)
	if err != nil {
		redirectMsg(w, r, "/usuarios", "No se pudo actualizar la contraseña.", "danger")
		return
	}
	if n, _ := result.RowsAffected(); n == 0 {
		redirectMsg(w, r, "/usuarios", "El usuario no existe.", "warning")
		return
	}
	redirectMsg(w, r, "/usuarios", "Contraseña de "+user+" actualizada.", "success")
}

// currentERPUser devuelve el usuario autenticado: del contexto del portero, de
// la cabecera que inyecta el ESB o, en último caso, de la cookie firmada.
func currentERPUser(r *http.Request) string {
	if s, ok := erpSessionFromContext(r.Context()); ok {
		return s.User
	}
	if user := strings.TrimSpace(r.Header.Get("X-ERP-User")); user != "" {
		return user
	}
	if s, ok := erpSessionFromRequest(r); ok {
		return s.User
	}
	return ""
}
