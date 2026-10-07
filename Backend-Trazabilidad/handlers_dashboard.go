package main

import (
	"net/http"
)

// countTable devuelve el número de filas de una tabla (con manejo de error interno).
func countTable(db interface {
	QueryRow(string, ...any) interface{ Scan(...any) error }
}, tbl string) int64 {
	// no usado: placeholder evitado
	return 0
}

func (a *App) hDashboard(w http.ResponseWriter, r *http.Request) {
	db := a.db

	type card struct {
		Label, URL, Icon, Color string
		Count                   int64
	}
	cards := []card{}

	tablas := []struct{ lbl, url, icon, color, tbl string }{
		{"Trabajadores", "/trabajadores", "bi-people-fill", "primary", "trabajadores"},
		{"Roles", "/roles", "bi-person-badge", "info", "roles"},
		{"Proveedores", "/proveedores", "bi-truck", "success", "proveedores"},
		{"Clientes", "/clientes", "bi-person-hearts", "info", "clientes"},
		{"Productos", "/productos", "bi-box-seam", "warning", "productos"},
		{"Pedidos", "/pedidos", "bi-cart3", "danger", "pedidos"},
		{"Inventario", "/lotes", "bi-stack", "secondary", "lotes"},
		{"Compras", "/compras", "bi-bag-check", "dark", "compras"},
		{"Pagos", "/pagos", "bi-cash-stack", "primary", "comprobantes_pago"},
		{"Incidentes", "/incidentes", "bi-exclamation-triangle", "danger", "reportes_incidentes"},
	}
	for _, t := range tablas {
		var c int64
		_ = db.QueryRow("SELECT COUNT(*) FROM " + t.tbl).Scan(&c)
		cards = append(cards, card{t.lbl, t.url, t.icon, t.color, c})
	}

	pedidos, err := qAll(db, `SELECT p.codigo_pedido, p.fecha_hora_recepcion, p.estado,
		c.nombre_cliente AS cliente,
		(SELECT COUNT(*) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido) AS items
		FROM pedidos p JOIN vw_clientes_identidad c ON c.codigo_cliente=p.codigo_cliente
		ORDER BY p.fecha_hora_recepcion DESC LIMIT 6`)
	if err != nil {
		pedidos = []map[string]any{}
	}

	incidents, err := qAll(db, `SELECT i.id_incidente, i.codigo_incidente, i.fecha_incidente,
		i.tipo_incidente, i.descripcion, i.estado,
		COALESCE(t.nombres||' '||t.apellidos,'Sin asignar') AS responsable_nombre
		FROM reportes_incidentes i LEFT JOIN trabajadores t ON t.codigo_trabajador=i.responsable
		ORDER BY i.fecha_incidente DESC LIMIT 6`)
	if err != nil {
		incidents = []map[string]any{}
	}

	webResumen, _ := qOne(db, `SELECT (SELECT count(*) FROM web_catalogo_snapshot WHERE activo) AS productos,(SELECT count(*) FROM web_pedidos) AS pedidos,(SELECT ultimo_exito FROM web_integracion_estado WHERE id=1) AS ultimo_exito`)
	data := map[string]any{
		"Active": "/", "Nav": nav("/"),
		"Cards":               cards,
		"PedidosRecientes":    pedidos,
		"IncidentesRecientes": incidents,
		"WebResumen":          webResumen,
	}
	a.render(w, r, "dashboard", data)
}
