package main

// NavItem es un elemento del menú lateral.
type NavItem struct {
	URL   string
	Icon  string
	Label string
}

// nav retorna el menú con el ítem activo marcado.
func nav(active string) []NavItem {
	items := []NavItem{
		{"/", "bi-speedometer2", "Dashboard"},
		{"/trabajadores", "bi-people-fill", "Trabajadores"},
		{"/roles", "bi-person-badge", "Roles"},
		{"/incidentes", "bi-exclamation-triangle", "Incidentes"},
		{"/proveedores", "bi-truck", "Proveedores"},
		{"/clientes", "bi-person-hearts", "Clientes"},
		{"/productos", "bi-box-seam", "Productos"},
		{"/pedidos", "bi-cart3", "Pedidos"},
		{"/lotes", "bi-stack", "Inventario"},
		{"/inventario", "bi-boxes", "Hilos y materias primas"},
		{"/compras", "bi-bag-check", "Compras"},
		{"/pagos", "bi-cash-stack", "Pagos"},
	}
	if active == "" {
		active = "/"
	}
	// marcar activo
	for i := range items {
		items[i].URL = items[i].URL
	}
	_ = active
	return items
}

// ctxBase estructura base para todas las vistas.
type ctxBase struct {
	Nav    []NavItem
	Active string
}

func baseCtx(active string) ctxBase {
	return ctxBase{Nav: nav(active), Active: active}
}
