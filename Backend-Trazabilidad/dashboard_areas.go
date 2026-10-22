package main

import "strings"

type dashboardLink struct {
	Label, Description, URL, Icon string
}

type dashboardArea struct {
	Key, Label, Description, Icon, Group, Note string
	Links                                      []dashboardLink
}

func (a dashboardArea) URL() string { return "/?area=" + a.Key }

// One directory supplies the entry screen, area menus and breadcrumbs.
func dashboardAreas() []dashboardArea {
	return []dashboardArea{
		{Key: "pedidos", Label: "Pedidos y clientes", Description: "Ventas, seguimiento de entregas y fichas de clientes.", Icon: "bi-cart3", Group: "Ventas y catálogo",
			Links: []dashboardLink{
				{"Ver pedidos", "Consulta pedidos, estados y entregas de todos los canales.", "/pedidos", "bi-list-check"},
				{"Nuevo pedido", "Registra una venta o un requerimiento de un cliente.", "/pedidos/nuevo", "bi-plus-circle"},
				{"Clientes", "Personas y empresas, contactos y direcciones.", "/clientes", "bi-person-hearts"},
			}},
		{Key: "web", Label: "Tienda web", Description: "Pedidos online, publicación de prendas y sincronización.", Icon: "bi-globe2", Group: "Ventas y catálogo",
			Note: "Publica desde la ficha de cada prenda. La tienda recibe sus datos comerciales y devuelve los pedidos al ERP.",
			Links: []dashboardLink{
				{"Pedidos web", "Muestra únicamente pedidos cuyo canal es WEB.", "/pedidos?canal=WEB", "bi-bag-check"},
				{"Publicar o retirar prendas", "Abre una prenda del catálogo para gestionar su publicación.", "/productos", "bi-shop-window"},
				{"Disponibilidad para venta", "Consulta las unidades disponibles y reservadas por prenda.", "/stock-productos", "bi-shop"},
			}},
		{Key: "productos", Label: "Productos", Description: "Catálogo de prendas, fichas técnicas y composición textil.", Icon: "bi-box-seam", Group: "Ventas y catálogo",
			Note: "Aquí defines la prenda y sus materiales. Las existencias de prendas y de materia prima se consultan en sus áreas de inventario.",
			Links: []dashboardLink{
				{"Catálogo de prendas", "Consulta categorías, fichas técnicas, fotos y composición.", "/productos", "bi-grid"},
				{"Nueva prenda", "Crea una ficha y define la mezcla de hilos del producto.", "/productos/nuevo", "bi-plus-circle"},
			}},
		{Key: "prendas", Label: "Inventario de prendas", Description: "Producto terminado, lotes y unidades para vender.", Icon: "bi-stack", Group: "Inventarios y abastecimiento",
			Note: "Este inventario corresponde a prendas terminadas. Los hilos y sus kilogramos se manejan por separado en Materia prima.",
			Links: []dashboardLink{
				{"Stock comercial", "Unidades disponibles y reservadas para venta.", "/stock-productos", "bi-shop"},
				{"Lotes de prendas", "Existencias y trazabilidad de producto terminado.", "/lotes", "bi-stack"},
				{"Registrar lote de prendas", "Registra un lote de producto terminado.", "/lotes/nuevo", "bi-plus-circle"},
			}},
		{Key: "materia-prima", Label: "Materia prima", Description: "Hilos, kilogramos, ubicaciones, entradas y salidas.", Icon: "bi-boxes", Group: "Inventarios y abastecimiento",
			Note: "El inventario físico de hilos se controla por lote, ubicación y kg. Crear una compra o una ficha técnica no aumenta ni consume automáticamente estas existencias.",
			Links: []dashboardLink{
				{"Inventario de hilos", "Consulta materia prima, lotes, ubicaciones y salidas.", "/inventario", "bi-boxes"},
				{"Recibir una compra", "Abre la compra y registra la recepción de sus hilos.", "/compras", "bi-box-arrow-in-down"},
			}},
		{Key: "compras", Label: "Compras y proveedores", Description: "Abastecimiento de materiales, artículos y servicios.", Icon: "bi-truck", Group: "Inventarios y abastecimiento",
			Links: []dashboardLink{
				{"Ver compras", "Compras, artículos y recepciones pendientes.", "/compras", "bi-bag-check"},
				{"Nueva compra", "Registra hilos, insumos, equipos u otros artículos.", "/compras/nuevo", "bi-plus-circle"},
				{"Proveedores", "Fichas, contactos y direcciones de proveedores.", "/proveedores", "bi-truck"},
			}},
		{Key: "pagos", Label: "Pagos y comprobantes", Description: "Registro de pagos y aplicación a pedidos o compras.", Icon: "bi-cash-stack", Group: "Administración",
			Links: []dashboardLink{
				{"Ver comprobantes", "Consulta pagos registrados y sus aplicaciones.", "/pagos", "bi-receipt"},
				{"Registrar pago", "Añade un comprobante y su aplicación correspondiente.", "/pagos/nuevo", "bi-plus-circle"},
			}},
		{Key: "administracion", Label: "Personal y organización", Description: "Trabajadores, cargos, roles e incidentes internos.", Icon: "bi-people", Group: "Administración",
			Links: []dashboardLink{
				{"Trabajadores", "Fichas, cargos, sueldo acordado y permisos laborales.", "/trabajadores", "bi-people"},
				{"Roles y responsabilidades", "Organiza las funciones y asignaciones del equipo.", "/roles", "bi-person-badge"},
				{"Incidentes", "Consulta y registra incidencias del taller.", "/incidentes", "bi-exclamation-triangle"},
			}},
	}
}

func dashboardAreaByKey(key string) (dashboardArea, bool) {
	for _, area := range dashboardAreas() {
		if area.Key == key {
			return area, true
		}
	}
	return dashboardArea{}, false
}

func dashboardAreaForPath(path string) (dashboardArea, bool) {
	for prefix, key := range map[string]string{
		"/pedidos": "pedidos", "/clientes": "pedidos", "/productos": "productos",
		"/lotes": "prendas", "/stock-productos": "prendas", "/inventario": "materia-prima",
		"/compras": "compras", "/proveedores": "compras", "/pagos": "pagos",
		"/trabajadores": "administracion", "/roles": "administracion", "/incidentes": "administracion",
	} {
		if path == prefix || strings.HasPrefix(path, prefix+"/") {
			return dashboardAreaByKey(key)
		}
	}
	return dashboardArea{}, false
}
