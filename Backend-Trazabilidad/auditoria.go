package main

import (
	"net/http"
	"strings"
)

// La auditoría registra quién entró y qué intentó hacer. Es de solo lectura:
// sirve para revisar accesos y cambios, no para modificarlos.
func (a *App) auditoriaView(r *http.Request) (map[string]any, error) {
	user := strings.ToLower(strings.TrimSpace(r.URL.Query().Get("usuario")))
	route := strings.TrimSpace(r.URL.Query().Get("ruta"))
	rows, err := a.db.Query(`
		SELECT usuario, metodo, ruta, estado, ip,
		       to_char(creado_el,'YYYY-MM-DD HH24:MI:SS') AS fecha
		FROM erp_auditoria
		WHERE (? = '' OR usuario = ?)
		  AND (? = '' OR ruta ILIKE '%' || ? || '%')
		ORDER BY creado_el DESC
		LIMIT 200`, user, user, route, route)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	items := []map[string]any{}
	for rows.Next() {
		var usuario, metodo, path, ip, fecha string
		var estado int
		if err = rows.Scan(&usuario, &metodo, &path, &estado, &ip, &fecha); err != nil {
			return nil, err
		}
		items = append(items, map[string]any{
			"usuario": usuario, "metodo": metodo, "ruta": path,
			"estado": estado, "ip": ip, "fecha": fecha,
			"ok": estado >= 200 && estado < 400,
		})
	}
	if err = rows.Err(); err != nil {
		return nil, err
	}
	users, err := a.auditoriaUsers()
	if err != nil {
		return nil, err
	}
	return map[string]any{
		"Nav": nav("/auditoria"), "Active": "/auditoria",
		"Eventos": items, "Usuarios": users,
		"FiltroUsuario": user, "FiltroRuta": route,
		"Current": currentERPUser(r),
	}, nil
}

// auditoriaUsers alimenta el selector de filtro con quien realmente tiene
// actividad registrada, no solo con las cuentas existentes.
func (a *App) auditoriaUsers() ([]string, error) {
	rows, err := a.db.Query(`SELECT DISTINCT usuario FROM erp_auditoria ORDER BY usuario`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	users := []string{}
	for rows.Next() {
		var user string
		if err = rows.Scan(&user); err != nil {
			return nil, err
		}
		users = append(users, user)
	}
	return users, rows.Err()
}

func (a *App) hAuditoria(w http.ResponseWriter, r *http.Request) {
	data, err := a.auditoriaView(r)
	if err != nil {
		http.Error(w, "No se pudo cargar la auditoría.", http.StatusInternalServerError)
		return
	}
	a.render(w, r, "auditoria_list", data)
}
