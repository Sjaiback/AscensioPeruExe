package main

// NavItem es un elemento del menú lateral.
type NavItem struct {
	URL          string
	Icon         string
	Label        string
	Section      string
	SectionStart bool
	SectionIndex int
	SectionOpen  bool
}

// nav retorna el menú con el ítem activo marcado.
func nav(active string) []NavItem {
	items := []NavItem{
		{URL: "/", Icon: "bi-house-door", Label: "Inicio", Section: "Mi taller"},
		{URL: "/pedidos", Icon: "bi-bag", Label: "Pedidos", Section: "Ventas"},
		{URL: "/clientes", Icon: "bi-person", Label: "Clientes", Section: "Ventas"},
		{URL: "/?area=web", Icon: "bi-globe2", Label: "Tienda web", Section: "Ventas"},
		{URL: "/productos", Icon: "bi-grid", Label: "Prendas y fichas", Section: "Taller"},
		{URL: "/inventario", Icon: "bi-boxes", Label: "Hilos y materiales", Section: "Taller"},
		{URL: "/stock-productos", Icon: "bi-shop", Label: "Prendas para vender", Section: "Taller"},
		{URL: "/lotes", Icon: "bi-layers", Label: "Lotes de prendas", Section: "Taller"},
		{URL: "/compras", Icon: "bi-basket", Label: "Compras", Section: "Taller"},
		{URL: "/proveedores", Icon: "bi-truck", Label: "Proveedores", Section: "Taller"},
		{URL: "/pagos", Icon: "bi-wallet2", Label: "Pagos", Section: "Administración"},
		{URL: "/trabajadores", Icon: "bi-people", Label: "Equipo", Section: "Administración"},
		{URL: "/roles", Icon: "bi-person-badge", Label: "Cargos y funciones", Section: "Administración"},
		{URL: "/incidentes", Icon: "bi-flag", Label: "Incidentes", Section: "Administración"},
	}
	if active == "/pedidos?canal=WEB" {
		active = "/?area=web"
	}
	if active == "" {
		active = "/"
	}
	lastSection := ""
	sectionIndex := -1
	for i := range items {
		if items[i].Section != lastSection {
			sectionIndex++
		}
		items[i].SectionStart = items[i].Section != lastSection
		items[i].SectionIndex = sectionIndex
		items[i].SectionOpen = items[i].Section == sectionForActive(items, active)
		lastSection = items[i].Section
	}
	return items
}

func sectionForActive(items []NavItem, active string) string {
	if active == "/pedidos?canal=WEB" {
		return "Ventas"
	}
	for _, item := range items {
		if item.URL == active {
			return item.Section
		}
	}
	return "Inicio"
}

// ctxBase estructura base para todas las vistas.
type ctxBase struct {
	Nav    []NavItem
	Active string
}

func baseCtx(active string) ctxBase {
	return ctxBase{Nav: nav(active), Active: active}
}
