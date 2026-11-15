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
		{URL: "/pagos", Icon: "bi-wallet2", Label: "Pagos", Section: "Ventas"},
		{URL: "/?area=web", Icon: "bi-globe2", Label: "Tienda web", Section: "Ventas"},
		{URL: "/productos", Icon: "bi-grid", Label: "Catálogo de prendas", Section: "Productos"},
		{URL: "/stock-productos", Icon: "bi-shop", Label: "Stock de prendas", Section: "Productos"},
		{URL: "/inventario", Icon: "bi-boxes", Label: "Hilos y materiales", Section: "Inventario y compras"},
		{URL: "/lotes", Icon: "bi-layers", Label: "Trazabilidad de prendas", Section: "Inventario y compras"},
		{URL: "/compras", Icon: "bi-basket", Label: "Compras", Section: "Inventario y compras"},
		{URL: "/proveedores", Icon: "bi-truck", Label: "Proveedores", Section: "Inventario y compras"},
		{URL: "/trabajadores", Icon: "bi-people", Label: "Trabajadores", Section: "Equipo"},
		{URL: "/roles", Icon: "bi-person-badge", Label: "Cargos y funciones", Section: "Equipo"},
		{URL: "/incidentes", Icon: "bi-flag", Label: "Incidentes", Section: "Equipo"},
		{URL: "/usuarios", Icon: "bi-person-gear", Label: "Usuarios y accesos", Section: "Administración"},
		{URL: "/auditoria", Icon: "bi-clipboard-check", Label: "Auditoría", Section: "Administración"},
	}
	if active == "/pedidos?canal=WEB" {
		active = "/?area=web"
	}
	if active == "" {
		active = "/"
	}
	return decorateNav(items, active)
}

// decorateNav marca el inicio de cada sección y el grupo abierto.
func decorateNav(items []NavItem, active string) []NavItem {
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

// navAllowed indica qué secciones exige el rol. El gate ya bloquea las rutas;
// esto solo evita mostrar accesos que terminarían en 403.
func navAllowed(role, url string) bool {
	if role == "admin" {
		return true
	}
	return url != "/usuarios" && url != "/auditoria"
}

// filterNav aplica la visibilidad del rol y renumera las secciones restantes.
func filterNav(items []NavItem, role, active string) []NavItem {
	if role == "admin" || len(items) == 0 {
		return items
	}
	visible := make([]NavItem, 0, len(items))
	for _, item := range items {
		if navAllowed(role, item.URL) {
			visible = append(visible, item)
		}
	}
	return decorateNav(visible, active)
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
