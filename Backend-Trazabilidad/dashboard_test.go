package main

import (
	"net/http/httptest"
	"strings"
	"testing"
)

func TestDashboardTaskPages(t *testing.T) {
	templates, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{tpl: templates} // Navigation must work without querying a database.
	for _, tc := range []struct{ url, title string }{{"/", ""}, {"/?area=web", "Tienda web"}} {
		w := httptest.NewRecorder()
		app.hDashboard(w, httptest.NewRequest("GET", tc.url, nil))
		body := w.Body.String()
		if w.Code != 200 || (tc.title != "" && !strings.Contains(body, tc.title)) {
			t.Fatalf("%s: %d %s", tc.url, w.Code, body)
		}
		if strings.Contains(body, "Abrir área") || strings.Contains(body, "sidebar-group") {
			t.Fatal("intermediate or nested navigation returned")
		}
		if !strings.Contains(body, `aria-label="Navegación principal"`) || !strings.Contains(body, "erp-search-dialog") {
			t.Fatal("missing accessible navigation")
		}
		if tc.url == "/" {
			for _, target := range []string{"/pedidos/nuevo", "/compras/nuevo", "/productos/nuevo", "/pagos/nuevo", "/inventario"} {
				if !strings.Contains(body, `href="`+target+`"`) {
					t.Fatalf("missing direct task %s", target)
				}
			}
		} else if !strings.Contains(body, "No se pudo consultar") {
			t.Fatal("missing truthful unavailable integration state")
		}
	}
	for _, area := range dashboardAreas() {
		if area.Key == "web" {
			continue
		}
		w := httptest.NewRecorder()
		app.hDashboard(w, httptest.NewRequest("GET", area.URL(), nil))
		if w.Code != 302 || w.Header().Get("Location") != area.Links[0].URL {
			t.Fatalf("legacy area %s must lead directly to its module", area.Key)
		}
	}
	for _, target := range []string{"/?area=inexistente", "/no-existe"} {
		w := httptest.NewRecorder()
		app.hDashboard(w, httptest.NewRequest("GET", target, nil))
		if w.Code != 404 {
			t.Fatalf("%s: expected 404, got %d", target, w.Code)
		}
	}
}

func TestDashboardFlatNavigation(t *testing.T) {
	seen := map[string]bool{}
	for _, item := range nav("/inventario") {
		if seen[item.URL] {
			t.Fatalf("duplicate navigation URL %s", item.URL)
		}
		seen[item.URL] = true
		if strings.Contains(item.URL, "?area=") && item.URL != "/?area=web" {
			t.Fatalf("unnecessary intermediate page %s", item.URL)
		}
	}
	for _, target := range []string{"/", "/pedidos", "/clientes", "/productos", "/inventario", "/stock-productos", "/lotes", "/compras", "/proveedores", "/pagos", "/trabajadores", "/roles", "/incidentes", "/?area=web"} {
		if !seen[target] {
			t.Fatalf("missing module %s", target)
		}
	}
	for path, want := range map[string]string{"/inventario": "materia-prima", "/inventario/lotes/LOT/salida": "materia-prima", "/lotes": "prendas", "/stock-productos": "prendas", "/productos/PRD/publicar": "productos", "/trabajadores/TR": "administracion"} {
		area, ok := dashboardAreaForPath(path)
		if !ok || area.Key != want {
			t.Fatalf("%s: got %s want %s", path, area.Key, want)
		}
	}
	if _, ok := dashboardAreaForPath("/inventario-falso"); ok {
		t.Fatal("accepted invalid prefix")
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

func TestERPPageNames(t *testing.T) {
	for route, want := range map[string]string{"/inventario/HILO": "Hilos y materiales", "/stock-productos": "Stock de prendas", "/productos/nuevo": "Catálogo de prendas", "/trabajadores": "Trabajadores"} {
		if got := erpPageForRequest(httptest.NewRequest("GET", route, nil)).Title; got != want {
			t.Fatalf("%s: %s", route, got)
		}
	}
}

func TestMaterialDetailKeepsKilogramInputLimits(t *testing.T) {
	templates, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{tpl: templates}
	w := httptest.NewRecorder()
	app.render(w, httptest.NewRequest("GET", "/inventario/HILO", nil), "inventario_detail", map[string]any{
		"Active": "/inventario", "Nav": nav("/inventario"),
		"H":     map[string]any{"nombre": "Hilo de prueba", "stock_gramos": 500, "disponible_gramos": 500},
		"Lotes": []map[string]any{{"codigo_lote": "LOT", "estado": "DISPONIBLE", "stock_actual": "0.500", "stock_gramos": 500, "codigo_ubicacion": "ALM"}},
	})
	if w.Code != 200 {
		t.Fatal(w.Body.String())
	}
	for _, expected := range []string{`max="0.500"`, `name="cantidad_kg"`, "Cantidad que sale (kg)", "1 kg = 1,000 g", "Datos técnicos y procedencia"} {
		if !strings.Contains(w.Body.String(), expected) {
			t.Fatalf("missing %s", expected)
		}
	}
}
