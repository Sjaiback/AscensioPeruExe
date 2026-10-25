package main

import "net/http"

// The entry screen is a directory, not a mixture of unrelated operational data.
// Navigation remains available even when the synchronization is unavailable.
func (a *App) hDashboard(w http.ResponseWriter, r *http.Request) {
	if r.URL.Path != "/" {
		http.NotFound(w, r)
		return
	}
	data := map[string]any{"Active": "/", "Nav": nav("/"), "Areas": dashboardAreas()}
	if key := r.URL.Query().Get("area"); key != "" {
		area, ok := dashboardAreaByKey(key)
		if !ok {
			http.NotFound(w, r)
			return
		}
		if key != "web" {
			http.Redirect(w, r, area.Links[0].URL, http.StatusFound)
			return
		}
		data["Area"] = area
		data["Active"] = area.URL()
		data["Nav"] = nav(area.URL())
		if area.Key == "web" && a.db != nil {
			resumen, err := qOne(a.db, `SELECT (SELECT count(*) FROM web_catalogo_snapshot WHERE activo) AS productos,(SELECT count(*) FROM web_pedidos) AS pedidos,(SELECT ultimo_exito FROM web_integracion_estado WHERE id=1) AS ultimo_exito`)
			if err == nil {
				data["WebResumen"] = resumen
			}
		}
	}
	a.render(w, r, "dashboard", data)
}
