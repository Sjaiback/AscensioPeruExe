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
		Label, URL, Icon, Color, Sector string
		Count                           int64
	}
	cards := []card{}

	tablas := []struct{ lbl, url, icon, color, sector, tbl string }{
		{"Pedidos", "/pedidos", "bi-cart3", "danger", "Comercial", "pedidos"},
		{"Clientes", "/clientes", "bi-person-hearts", "info", "Comercial", "clientes"},
		{"Productos", "/productos", "bi-box-seam", "warning", "Catálogo", "productos"},
		{"Inventario de prendas", "/lotes", "bi-stack", "secondary", "Logística e inventario", "inventario_prendas"},
		{"Stock comercial", "/stock-productos", "bi-shop", "success", "Logística e inventario", "stock_productos"},
		{"Materia prima · hilos", "/inventario", "bi-boxes", "success", "Logística e inventario", "inventario_materia_prima"},
		{"Compras", "/compras", "bi-bag-check", "dark", "Abastecimiento", "compras"},
		{"Proveedores", "/proveedores", "bi-truck", "success", "Abastecimiento", "proveedores"},
		{"Pagos y comprobantes", "/pagos", "bi-cash-stack", "primary", "Finanzas", "comprobantes_pago"},
		{"Trabajadores", "/trabajadores", "bi-people-fill", "primary", "Personas", "trabajadores"},
		{"Roles", "/roles", "bi-person-badge", "info", "Personas", "roles"},
		{"Incidentes", "/incidentes", "bi-exclamation-triangle", "danger", "Personas", "reportes_incidentes"},
	}
	for _, t := range tablas {
		var c int64
		if t.tbl == "inventario_prendas" {
			_ = db.QueryRow("SELECT COUNT(*) FROM lotes WHERE tipo_lote='PRODUCTO_TERMINADO'").Scan(&c)
		} else if t.tbl == "inventario_materia_prima" {
			_ = db.QueryRow("SELECT COUNT(*) FROM lotes WHERE tipo_lote='MATERIA_PRIMA'").Scan(&c)
		} else {
			_ = db.QueryRow("SELECT COUNT(*) FROM " + t.tbl).Scan(&c)
		}
		cards = append(cards, card{Label: t.lbl, URL: t.url, Icon: t.icon, Color: t.color, Sector: t.sector, Count: c})
	}
	var pendingOrders, pendingShipments int64
	_ = db.QueryRow(`SELECT COUNT(*) FROM pedidos WHERE estado IN ('COTIZADO','CONFIRMADO','EN_PRODUCCION','PREPARACION')`).Scan(&pendingOrders)
	_ = db.QueryRow(`SELECT COUNT(*) FROM pedidos WHERE estado='PREPARACION'`).Scan(&pendingShipments)
	operativos := []map[string]any{
		{"Label": "Pedidos pendientes", "Description": "Confirmar, producir o preparar", "URL": "/pedidos", "Icon": "bi-hourglass-split", "Color": "warning", "Count": pendingOrders},
		{"Label": "Envíos por preparar", "Description": "Pedidos en preparación", "URL": "/pedidos?buscar=PREPARACION", "Icon": "bi-truck", "Color": "info", "Count": pendingShipments},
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
		"Operativos":          operativos,
		"PedidosRecientes":    pedidos,
		"IncidentesRecientes": incidents,
		"WebResumen":          webResumen,
	}
	a.render(w, r, "dashboard", data)
}
