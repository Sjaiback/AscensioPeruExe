package main

import (
	"bytes"
	"embed"
	"fmt"
	"html/template"
	"net/http"
	"net/url"
	"strconv"
	"strings"
)

//go:embed templates/*.html
var templatesFS embed.FS

// TemplateMap contiene todas las plantillas parseadas por nombre.
type TemplateMap struct {
	routes map[string]*template.Template
}

// parseTemplates carga todas las plantillas html de templates/.
func parseTemplates() (*TemplateMap, error) {
	fmap := template.FuncMap{
		"erpCSS":   erpCSS,
		"erpJS":    erpJS,
		"erpLogo":  erpLogo,
		"strval":   strVal,
		"lower":    strings.ToLower,
		"upper":    strings.ToUpper,
		"money":    moneyFmt,
		"price":    priceFmt,
		"datef":    dateFmt,
		"dateTf":   dateTimeFmt,
		"statusBG": statusBadge,
		"join":     strings.Join,
		"lowStock": lowStock,
	}
	entries, err := templatesFS.ReadDir("templates")
	if err != nil {
		return nil, err
	}
	tm := &TemplateMap{routes: map[string]*template.Template{}}
	for _, e := range entries {
		name := e.Name()
		if !strings.HasSuffix(name, ".html") || name == "base.html" {
			continue
		}
		// El login no comparte el layout con navegación: es una página pública.
		if name == "login.html" {
			t, err := template.New("login.html").Funcs(fmap).ParseFS(templatesFS, "templates/login.html")
			if err != nil {
				return nil, fmt.Errorf("parse %s: %w", name, err)
			}
			tm.routes["login"] = t
			continue
		}
		tplName := strings.TrimSuffix(name, ".html")
		t, err := template.New("base.html").Funcs(fmap).ParseFS(templatesFS,
			"templates/base.html", "templates/"+name)
		if err != nil {
			return nil, fmt.Errorf("parse %s: %w", name, err)
		}
		tm.routes[tplName] = t
	}
	return tm, nil
}

// render ejecuta una plantilla con layout base e inyecta el flash.
func (a *App) render(w http.ResponseWriter, r *http.Request, name string, data map[string]any) {
	t, ok := a.tpl.routes[name]
	if !ok {
		http.Error(w, "Plantilla no encontrada: "+name, http.StatusInternalServerError)
		return
	}
	if data == nil {
		data = map[string]any{}
	}
	data["Page"] = erpPageForRequest(r)
	role := ""
	if s, ok := erpSessionFromRequest(r); ok {
		data["Usuario"] = s.Name
		data["UsuarioCuenta"] = s.User
		data["Rol"] = erpRoleLabel(s.Role)
		role = s.Role
	}
	area, hasArea := dashboardAreaForPath(r.URL.Path)
	if r.URL.Path == "/" {
		area, hasArea = dashboardAreaByKey(r.URL.Query().Get("area"))
	} else if r.URL.Path == "/pedidos" && r.URL.Query().Get("canal") == "WEB" {
		area, hasArea = dashboardAreaByKey("web")
		data["Active"] = "/pedidos?canal=WEB"
		data["Nav"] = nav("/pedidos?canal=WEB")
	}
	if hasArea {
		data["CurrentArea"] = area
	}
	if items, ok := data["Nav"].([]NavItem); ok {
		active, _ := data["Active"].(string)
		data["Nav"] = filterNav(items, role, active)
	}
	msg, kind := takeFlash(r, w)
	if msg != "" {
		data["flash"] = map[string]string{"message": msg, "kind": kind}
	}
	var buf bytes.Buffer
	if err := t.ExecuteTemplate(&buf, "base.html", data); err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(http.StatusOK)
	buf.WriteTo(w)
}

// renderStandalone ejecuta una plantilla que no usa base.html (por ejemplo el login).
func (a *App) renderStandalone(w http.ResponseWriter, name string, data map[string]any) {
	t, ok := a.tpl.routes[name]
	if !ok {
		http.Error(w, "Plantilla no encontrada: "+name, http.StatusInternalServerError)
		return
	}
	var buf bytes.Buffer
	if err := t.ExecuteTemplate(&buf, name+".html", data); err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	buf.WriteTo(w)
}

// setFlash almacena un mensaje flash para redirigir y mostrar.
func setFlash(w http.ResponseWriter, msg, kind string) {
	if kind == "" {
		kind = "success"
	}
	http.SetCookie(w, &http.Cookie{Name: "flash_msg", Value: url.QueryEscape(msg), Path: "/", MaxAge: 6, HttpOnly: true})
	http.SetCookie(w, &http.Cookie{Name: "flash_kind", Value: kind, Path: "/", MaxAge: 6, HttpOnly: true})
}

// takeFlash lee el flash de la request y lo limpia en la respuesta.
func takeFlash(r *http.Request, w http.ResponseWriter) (string, string) {
	msg, _ := r.Cookie("flash_msg")
	kind, _ := r.Cookie("flash_kind")
	if msg == nil || msg.Value == "" {
		return "", ""
	}
	k := "success"
	if kind != nil && kind.Value != "" {
		k = kind.Value
	}
	http.SetCookie(w, &http.Cookie{Name: "flash_msg", Value: "", Path: "/", MaxAge: -1})
	http.SetCookie(w, &http.Cookie{Name: "flash_kind", Value: "", Path: "/", MaxAge: -1})
	message, err := url.QueryUnescape(msg.Value)
	if err != nil {
		message = msg.Value
	}
	return message, k
}

// redirect con mensaje flash.
func redirectMsg(w http.ResponseWriter, r *http.Request, url, msg, kind string) {
	if msg != "" {
		setFlash(w, msg, kind)
	}
	http.Redirect(w, r, url, http.StatusSeeOther)
}

func moneyFmt(v any) string {
	if v == nil {
		return "0.00"
	}
	switch t := v.(type) {
	case float64:
		return fmt.Sprintf("%.2f", t)
	case int64:
		return fmt.Sprintf("%d.00", t)
	case int:
		return fmt.Sprintf("%d.00", t)
	case string:
		if t == "" {
			return "0.00"
		}
		return t
	default:
		return fmt.Sprintf("%v", v)
	}
}

func priceFmt(v any) string {
	if v == nil {
		return "—"
	}
	n, err := strconv.ParseFloat(strVal(v), 64)
	if err != nil {
		return strVal(v)
	}
	return fmt.Sprintf("%.2f", n)
}

func lowStock(v any) bool {
	n, err := strconv.ParseFloat(strings.TrimSpace(strVal(v)), 64)
	return err == nil && n <= 5
}

func dateFmt(v any) string {
	s := strVal(v)
	if len(s) >= 10 {
		return s[:10]
	}
	return s
}

func dateTimeFmt(v any) string {
	s := strVal(v)
	if len(s) >= 19 {
		return s[:19]
	}
	return s
}

func statusBadge(v any) string {
	s := strings.ToUpper(strVal(v))
	switch s {
	case "ACTIVO", "DISPONIBLE", "PAGADO", "ENTREGADO", "CERRADO", "SI", "TRABAJA", "RESUELTO", "CONFIRMADO", "ATENDIDO", "CONSULTADO":
		return "badge text-bg-success"
	case "COTIZADO", "EMITIDO", "PENDIENTE", "SOLICITADO", "EN_PRODUCCION", "CONCILIADO", "EN_INVESTIGACION":
		return "badge text-bg-primary"
	case "RESERVADO", "CONSUMIDA", "PREPARACION":
		return "badge text-bg-info"
	case "DESPACHADO", "CUARENTENA", "PARCIAL", "OBSERVADO", "EN_EVALUACION", "PROSPECTO":
		return "badge text-bg-warning"
	case "INACTIVO", "DESCONTINUADO", "ANULADO", "RECHAZADO", "CANCELADO", "NO_TRABAJA", "NO", "BLOQUEADO":
		return "badge text-bg-danger"
	default:
		return "badge text-bg-secondary"
	}
}

// migrate crea tablas nuevas si no existen (no rompe BDD existente).
func (a *App) migrate() error {
	if _, err := a.db.Exec(purchaseItemsDDL); err != nil {
		return err
	}
	if err := a.migrateProductCategories(); err != nil {
		return err
	}
	if _, err := a.db.Exec(workerSalaryDDL); err != nil {
		return err
	}
	if err := a.migrateClientProfiles(); err != nil {
		return err
	}
	if err := a.migrateProductStock(); err != nil {
		return err
	}
	stmts := []string{
		`CREATE TABLE IF NOT EXISTS reportes_incidentes (
			id_incidente INTEGER PRIMARY KEY,
			codigo_incidente TEXT NOT NULL UNIQUE,
			modulo TEXT NOT NULL DEFAULT 'SEGURIDAD',
			tipo_incidente TEXT NOT NULL DEFAULT 'OBSERVADO',
			fecha_incidente TIMESTAMP NOT NULL DEFAULT now(),
			descripcion TEXT NOT NULL,
			accion_realizada TEXT,
			responsable TEXT,
			estado TEXT NOT NULL DEFAULT 'OBSERVADO',
			FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador)
		)`,
		`CREATE TABLE IF NOT EXISTS producto_publicaciones (
			codigo_producto TEXT PRIMARY KEY,
			slug_tienda TEXT NOT NULL,
			precio NUMERIC(10,2) NOT NULL DEFAULT 0,
			estado TEXT NOT NULL DEFAULT 'publicado',
			mensaje TEXT,
			publicado_el TIMESTAMP NOT NULL DEFAULT now(),
			UNIQUE (slug_tienda)
		)`,
	}
	for _, s := range stmts {
		if _, err := a.db.Exec(s); err != nil {
			return err
		}
	}

	// Explicitly authorized initial catalogs and supplier yarns, applied once.
	if err := a.migrateYarnInventory(); err != nil {
		return err
	}
	_, err := a.db.Exec(garmentCompositionDDL)
	return err
}
