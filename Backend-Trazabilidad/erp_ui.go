package main

import (
	_ "embed"
	"encoding/base64"
	"html/template"
	"net/http"
	"strings"
)

// Trusted, embedded presentation assets: no runtime configuration or credentials.
//
//go:embed static/erp.css
var erpStyles string

//go:embed static/ascencio-horizontal.png
var erpLogoPNG []byte

//go:embed static/erp.js
var erpScript string

func erpCSS() template.CSS { return template.CSS(erpStyles) }
func erpJS() template.JS   { return template.JS(erpScript) }
func erpLogo() template.URL {
	return template.URL("data:image/png;base64," + base64.StdEncoding.EncodeToString(erpLogoPNG))
}

type erpPage struct{ Title, Hint, URL string }

func erpPageForRequest(r *http.Request) erpPage {
	if r.URL.Path == "/" {
		if r.URL.Query().Get("area") == "web" {
			return erpPage{"Tienda web", "Publica prendas y atiende los pedidos de internet.", "/?area=web"}
		}
		return erpPage{"Inicio", "Tu taller, en orden.", "/"}
	}
	pages := map[string]erpPage{
		"pedidos":         {"Pedidos", "Registra una venta, revisa su avance y organiza la entrega.", "/pedidos"},
		"clientes":        {"Clientes", "Personas y empresas que compran tus prendas.", "/clientes"},
		"productos":       {"Catálogo de prendas", "Define los modelos y su composición para fabricarlos.", "/productos"},
		"inventario":      {"Hilos y materiales", "Consulta lo que tienes en almacén. Las compras ingresan al registrar su recepción.", "/inventario"},
		"stock-productos": {"Stock de prendas", "Controla las unidades listas para vender y publicar.", "/stock-productos"},
		"lotes":           {"Trazabilidad de prendas", "Consulta lotes, origen y recorrido de las prendas.", "/lotes"},
		"compras":         {"Compras", "Registra lo que compras y confirma los materiales que recibes.", "/compras"},
		"proveedores":     {"Proveedores", "Contactos y datos de quienes abastecen el taller.", "/proveedores"},
		"pagos":           {"Pagos", "Registra comprobantes y vincúlalos a pedidos o compras.", "/pagos"},
		"trabajadores":    {"Equipo", "Personas del taller, sus cargos y permisos laborales.", "/trabajadores"},
		"roles":           {"Cargos y funciones", "Organiza las responsabilidades de tu equipo.", "/roles"},
		"incidentes":      {"Incidentes", "Registra lo ocurrido y las acciones para resolverlo.", "/incidentes"},
		"usuarios":        {"Usuarios y accesos", "Crea cuentas, define su rol y restablece contraseñas.", "/usuarios"},
		"auditoria":       {"Auditoría", "Revisa quién entró y qué acciones se registraron.", "/auditoria"},
		"cuenta":          {"Mi cuenta", "Cambia la contraseña con la que entras al taller.", "/cuenta/contrasena"},
	}
	first := strings.Split(strings.TrimPrefix(r.URL.Path, "/"), "/")[0]
	if page, ok := pages[first]; ok {
		return page
	}
	return erpPage{"Taller", "", "/"}
}
