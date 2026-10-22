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
		{URL: "/", Icon: "bi-speedometer2", Label: "Resumen", Section: "Inicio"},
		{URL: "/pedidos", Icon: "bi-cart3", Label: "Pedidos", Section: "Comercial"},
		{URL: "/clientes", Icon: "bi-person-hearts", Label: "Clientes", Section: "Comercial"},
		{URL: "/productos", Icon: "bi-box-seam", Label: "Productos", Section: "Catálogo"},
		{URL: "/lotes", Icon: "bi-stack", Label: "Inventario de prendas", Section: "Logística e inventario"},
		{URL: "/stock-productos", Icon: "bi-shop", Label: "Stock comercial", Section: "Logística e inventario"},
		{URL: "/inventario", Icon: "bi-boxes", Label: "Materia prima · hilos", Section: "Logística e inventario"},
		{URL: "/compras", Icon: "bi-bag-check", Label: "Compras", Section: "Abastecimiento"},
		{URL: "/proveedores", Icon: "bi-truck", Label: "Proveedores", Section: "Abastecimiento"},
		{URL: "/pagos", Icon: "bi-cash-stack", Label: "Pagos y comprobantes", Section: "Finanzas"},
		{URL: "/trabajadores", Icon: "bi-people-fill", Label: "Trabajadores", Section: "Personas"},
		{URL: "/roles", Icon: "bi-person-badge", Label: "Roles", Section: "Personas"},
		{URL: "/incidentes", Icon: "bi-exclamation-triangle", Label: "Incidentes", Section: "Personas"},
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
