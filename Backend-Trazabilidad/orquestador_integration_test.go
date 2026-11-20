package main

import (
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
)

func TestSOAOrchestratedProcessesCommunicateThroughESB(t *testing.T) {
	token := strings.Repeat("o", 40)
	calls := map[string]int{}
	fixtures := map[string]http.Handler{
		"crm": http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			calls["crm"]++
			if r.URL.Path != "/api/soa/v1/crm/referencias/clientes" || r.URL.Query().Get("codigo") != "CLI-01" {
				t.Errorf("unexpected CRM request: %s", r.URL.String())
			}
			soaJSON(w, 200, map[string]any{"data": []any{map[string]any{"codigo": "CLI-01", "nombre": "Ana Cliente"}}, "limit": 200, "offset": 0})
		}),
		"catalogo": http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			calls["catalogo"]++
			switch r.URL.Path {
			case "/api/soa/v1/catalogo/referencias/productos":
				soaJSON(w, 200, map[string]any{"data": []any{map[string]any{"codigo": "PON-01", "nombre": "Poncho", "estado": "ACTIVO"}}, "limit": 200, "offset": 0})
			case "/api/soa/v1/catalogo/referencias/composicion":
				soaJSON(w, 200, map[string]any{"data": []any{map[string]any{"codigo_producto": "PON-01", "codigo_materia": "HIL-01", "gramos_por_prenda": 240.0, "merma_gramos": 10.0, "materia_nombre": "Baby alpaca"}}, "limit": 200, "offset": 0})
			default:
				t.Errorf("unexpected catalog route: %s", r.URL.Path)
				http.NotFound(w, r)
			}
		}),
		"inventario": http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			calls["inventario"]++
			switch r.URL.Path {
			case "/api/soa/v1/inventario/referencias/stock-productos":
				soaJSON(w, 200, map[string]any{"data": []any{map[string]any{"codigo": "PON-01", "unidades_disponibles": 4.0}}, "limit": 200, "offset": 0})
			case "/api/soa/v1/inventario/referencias/stock-hilos":
				soaJSON(w, 200, map[string]any{"data": []any{map[string]any{"codigo": "HIL-01", "gramos_disponibles": 500.0}}, "limit": 200, "offset": 0})
			default:
				t.Errorf("unexpected inventory route: %s", r.URL.Path)
				http.NotFound(w, r)
			}
		}),
		"pedidos": http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			calls["pedidos"]++
			if r.URL.Path != "/api/soa/v1/pedidos/referencias/pedido-detalle" || r.URL.Query().Get("pedido") != "PED-01" {
				t.Errorf("unexpected order request: %s", r.URL.String())
			}
			soaJSON(w, 200, map[string]any{"data": []any{map[string]any{"codigo_pedido": "PED-01", "codigo_cliente": "CLI-01", "estado": "CONFIRMADO", "item": 1, "codigo_producto": "PON-01", "cantidad": 2.0, "unidad_codigo": "UNIDAD"}}, "limit": 200, "offset": 0})
		}),
	}
	targets := map[string]*url.URL{}
	var upstreams []*httptest.Server
	for name, fixture := range fixtures {
		name, fixture := name, fixture
		server := httptest.NewServer(soaBoundary(name, token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			if r.Header.Get("X-SOA-Caller") != "orquestador" {
				t.Errorf("%s received wrong consumer %q", name, r.Header.Get("X-SOA-Caller"))
			}
			fixture.ServeHTTP(w, r)
		})))
		upstreams = append(upstreams, server)
		parsed, _ := url.Parse(server.URL)
		targets[name] = parsed
	}
	defer func() {
		for _, server := range upstreams {
			server.Close()
		}
	}()

	// Reserve the ESB address first so the orchestration process can discover
	// and call that stable endpoint before the ESB starts accepting requests.
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	busURL := "http://" + listener.Addr().String()
	serviceClient, err := newSOAServiceClient("orquestador", busURL, token)
	if err != nil {
		t.Fatal(err)
	}
	orchestrator := httptest.NewServer(newSOAOrchestratorHandler(token, serviceClient))
	defer orchestrator.Close()
	orchestratorURL, _ := url.Parse(orchestrator.URL)
	targets["orquestador"] = orchestratorURL
	bus := httptest.NewUnstartedServer(newSOABus(token, targets))
	bus.Listener = listener
	bus.Start()
	defer bus.Close()
	if bus.URL != busURL {
		t.Fatalf("ESB endpoint changed after registration: %s != %s", bus.URL, busURL)
	}

	for _, tc := range []struct{ path, body, want string }{
		{"/orquestacion/pedidos/validar", `{"codigo_cliente":"CLI-01","items":[{"codigo_producto":"PON-01","cantidad":3}]}`, `"status":"LISTO"`},
		{"/orquestacion/produccion/verificar", `{"codigo_pedido":"PED-01"}`, `"status":"LISTO"`},
	} {
		req, err := http.NewRequest(http.MethodPost, bus.URL+tc.path, strings.NewReader(tc.body))
		if err != nil {
			t.Fatal(err)
		}
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Origin", bus.URL)
		response, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		body, readErr := io.ReadAll(response.Body)
		response.Body.Close()
		if readErr != nil {
			t.Fatal(readErr)
		}
		if response.StatusCode != http.StatusOK || !strings.Contains(string(body), tc.want) {
			t.Fatalf("%s: status=%d body=%s", tc.path, response.StatusCode, body)
		}
	}
	for _, service := range []string{"crm", "catalogo", "inventario", "pedidos"} {
		if calls[service] == 0 {
			t.Errorf("the compositions never called %s", service)
		}
	}
	if calls["catalogo"] < 2 || calls["inventario"] < 2 {
		t.Fatalf("expected both three-service processes; calls=%v", calls)
	}
}

func TestSOAOrchestrationRejectsInvalidInput(t *testing.T) {
	token := strings.Repeat("o", 40)
	client, err := newSOAServiceClient("orquestador", "", token)
	if err != nil {
		t.Fatal(err)
	}
	h := newSOAOrchestratorHandler(token, client)
	for _, tc := range []struct {
		path, body string
		want       int
	}{
		{"/orquestacion/pedidos/validar", `{"codigo_cliente":"","items":[]}`, http.StatusUnprocessableEntity},
		{"/orquestacion/produccion/verificar", `{"codigo_pedido":"P","unexpected":true}`, http.StatusBadRequest},
	} {
		r := httptest.NewRequest(http.MethodPost, "http://erp.local"+tc.path, strings.NewReader(tc.body))
		r.Header.Set("Origin", "http://erp.local")
		r.Header.Set("X-SOA-Token", token)
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if w.Code != tc.want {
			t.Errorf("%s returned %d, want %d", tc.path, w.Code, tc.want)
		}
	}
	unauthorized := httptest.NewRequest(http.MethodPost, "http://erp.local/orquestacion/produccion/verificar", strings.NewReader(`{"codigo_pedido":"P"}`))
	unauthorized.Header.Set("Origin", "http://erp.local")
	w := httptest.NewRecorder()
	h.ServeHTTP(w, unauthorized)
	if w.Code != http.StatusUnauthorized {
		t.Fatalf("missing service token returned %d", w.Code)
	}
}
