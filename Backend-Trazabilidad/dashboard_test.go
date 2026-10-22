package main

import (
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestDashboardAreaPages(t *testing.T) {
	templates, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	// Nil DB intentionally proves the entry screen does not require SQL queries.
	app := &App{tpl: templates}
	cases := []struct{ url, title, file string }{{"/", "¿Qué necesitas gestionar?", "inicio"}}
	for _, area := range dashboardAreas() {
		cases = append(cases, struct{ url, title, file string }{area.URL(), area.Label, area.Key})
	}
	for _, tc := range cases {
		t.Run(tc.file, func(t *testing.T) {
			w := httptest.NewRecorder()
			app.hDashboard(w, httptest.NewRequest("GET", tc.url, nil))
			if w.Code != 200 {
				t.Fatalf("%s: %d %s", tc.url, w.Code, w.Body.String())
			}
			body := w.Body.String()
			if !strings.Contains(body, tc.title) {
				t.Fatalf("missing title %s", tc.title)
			}
			if strings.Contains(body, "Últimos pedidos") || strings.Contains(body, "Incidentes recientes") {
				t.Fatal("mixed operational tables returned to entry screen")
			}
			if tc.file == "inicio" && strings.Count(body, `class="workspace-tile workspace-tile-`) != len(dashboardAreas()) {
				t.Fatal("missing area buttons")
			}
			if tc.file != "inicio" && strings.Contains(body, `class="workspace-grid"`) {
				t.Fatal("area screen still shows all modules")
			}
			if tc.file == "web" && (strings.Contains(body, "Tienda web conectada") || !strings.Contains(body, "No se pudo consultar")) {
				t.Fatal("unavailable integration must not appear connected")
			}
			// Opt-in rendered fixtures for desktop/mobile browser review, never business data.
			if dir := os.Getenv("ERP_UI_PREVIEW_DIR"); dir != "" {
				if err := os.MkdirAll(dir, 0755); err != nil {
					t.Fatal(err)
				}
				if err := os.WriteFile(filepath.Join(dir, tc.file+".html"), w.Body.Bytes(), 0644); err != nil {
					t.Fatal(err)
				}
			}
		})
	}
	for _, url := range []string{"/?area=inexistente", "/no-existe"} {
		w := httptest.NewRecorder()
		app.hDashboard(w, httptest.NewRequest("GET", url, nil))
		if w.Code != 404 {
			t.Fatalf("%s: expected 404, got %d", url, w.Code)
		}
	}
}

func TestDashboardNavigationOwnership(t *testing.T) {
	seen := map[string]bool{}
	for _, area := range dashboardAreas() {
		if seen[area.Key] || len(area.Links) == 0 {
			t.Fatalf("invalid area %s", area.Key)
		}
		seen[area.Key] = true
		items := nav(area.URL())
		found := false
		for _, item := range items {
			if item.SectionOpen && item.Section != area.Label {
				t.Fatalf("wrong open section for %s", area.Key)
			}
			if item.URL == area.URL() {
				found = item.SectionOpen
			}
		}
		if !found {
			t.Fatalf("missing active area %s", area.Key)
		}
	}
	for path, want := range map[string]string{"/inventario": "materia-prima", "/inventario/lotes/LOT/salida": "materia-prima", "/lotes": "prendas", "/stock-productos": "prendas", "/productos/PRD/publicar": "productos", "/trabajadores/TR": "administracion"} {
		area, ok := dashboardAreaForPath(path)
		if !ok || area.Key != want {
			t.Fatalf("%s: got %s want %s", path, area.Key, want)
		}
	}
	if _, ok := dashboardAreaForPath("/inventario-falso"); ok {
		t.Fatal("accepted invalid route prefix")
	}
	if sectionForActive(nav("/pedidos?canal=WEB"), "/pedidos?canal=WEB") != "Tienda web" {
		t.Fatal("web orders belong in the web area")
	}
}

func TestPedidosWebFilterTemplate(t *testing.T) {
	templates, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{tpl: templates}
	w := httptest.NewRecorder()
	app.render(w, httptest.NewRequest("GET", "/pedidos?canal=WEB&buscar=ABC", nil), "pedidos_list", map[string]any{"Active": "/pedidos", "Nav": nav("/pedidos"), "Canal": "WEB", "Buscar": "ABC"})
	if w.Code != 200 {
		t.Fatal(w.Body.String())
	}
	for _, want := range []string{"Pedidos web", `name="canal" value="WEB"`, `href="/pedidos?canal=WEB"`, "Tienda web"} {
		if !strings.Contains(w.Body.String(), want) {
			t.Fatalf("missing %s", want)
		}
	}
	w = httptest.NewRecorder()
	app.hPedidosList(w, httptest.NewRequest("GET", "/pedidos?canal=incorrecto", nil))
	if w.Code != 400 {
		t.Fatalf("invalid channel status %d", w.Code)
	}
}
