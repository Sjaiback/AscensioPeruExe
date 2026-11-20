package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
)

func TestSOAOwnership(t *testing.T) {
	cases := map[string]string{"/": "portal", "/clientes/WEB-17": "crm", "/productos/PRD/publicar": "catalogo", "/lotes/DEMO": "inventario", "/inventario/lotes/X/salida": "inventario", "/compras/COM/recibir/2": "compras", "/proveedores": "compras", "/pedidos/ABC/estado-web": "pedidos", "/pagos/nuevo": "pagos", "/trabajadores/TR/permisos/nuevo": "personal", "/roles": "personal", "/api/soa/v1/inventario/trazabilidad/LOT": "inventario", "/api/v1/products": "comercio", "/cliente-acceso/google": "comercio", "/desconocido": "", "/clientes-falso": "", "/api/soa/v1/incorrecto": ""}
	for path, want := range cases {
		if got := soaOwner(path); got != want {
			t.Errorf("%s: got %s want %s", path, got, want)
		}
	}
}

func TestSOABoundary(t *testing.T) {
	token := strings.Repeat("a", 32)
	h := soaBoundary("crm", token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(204) }))
	for _, tc := range []struct {
		path, token string
		status      int
	}{{"/clientes", token, 204}, {"/pedidos", token, 404}, {"/clientes", "", 401}, {"/internal/health", token, 204}, {"/api/soa/v1/inventario/existencias", token, 404}} {
		r := httptest.NewRequest("GET", tc.path, nil)
		r.Header.Set("X-SOA-Token", tc.token)
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if w.Code != tc.status {
			t.Errorf("%s status %d", tc.path, w.Code)
		}
	}
}

func TestSOABusRoutesAndMediates(t *testing.T) {
	token := strings.Repeat("a", 32)
	for _, service := range []string{"crm", "comercio"} {
		t.Run(service, func(t *testing.T) {
			up := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if service == "crm" && r.Header.Get("X-SOA-Token") != token {
					t.Error("missing internal token")
				}
				if service == "comercio" && r.Header.Get("X-SOA-Token") != "" {
					t.Error("token leaked to commerce")
				}
				if r.Header.Get("X-Request-ID") == "" || r.Header.Get("X-Request-ID") == "spoof" {
					t.Error("invalid correlation")
				}
				if r.URL.Query().Get("limit") != "7" {
					t.Error("lost query")
				}
				if r.Method != "POST" {
					t.Error("method changed")
				}
				w.Header().Set("Location", "/clientes/ABC")
				w.WriteHeader(303)
			}))
			defer up.Close()
			u, _ := url.Parse(up.URL)
			h := newSOABus(token, map[string]*url.URL{service: u})
			path := "/clientes/nuevo?limit=7"
			if service == "comercio" {
				path = "/api/v1/checkout?limit=7"
			}
			r := httptest.NewRequest("POST", path, strings.NewReader("name=demo"))
			r.Header.Set("X-Request-ID", "spoof")
			r.Header.Set("X-SOA-Token", "spoof")
			w := httptest.NewRecorder()
			h.ServeHTTP(w, r)
			if w.Code != 303 || w.Header().Get("Location") != "/clientes/ABC" {
				t.Errorf("response: %d", w.Code)
			}
		})
	}
}

func TestSOAServiceDiscoveryRegistryAndLookup(t *testing.T) {
	token := strings.Repeat("d", 40)
	crm := httptest.NewServer(soaBoundary("crm", token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/internal/health" {
			t.Errorf("unexpected health path %s", r.URL.Path)
		}
		w.WriteHeader(http.StatusOK)
	})))
	defer crm.Close()
	target, _ := url.Parse(crm.URL)
	h := newSOABus(token, map[string]*url.URL{"crm": target})
	w := httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/soa/services/crm", nil))
	if w.Code != http.StatusOK {
		t.Fatalf("lookup status=%d body=%s", w.Code, w.Body.String())
	}
	var service map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &service); err != nil {
		t.Fatal(err)
	}
	if service["name"] != "crm" || service["protocol"] != "HTTP/REST" || service["status"] != "healthy" {
		t.Fatalf("unexpected discovery record: %#v", service)
	}
	contractBytes, err := soaContractDocument()
	if err != nil {
		t.Fatal(err)
	}
	var contract map[string]any
	if err := json.Unmarshal(contractBytes, &contract); err != nil {
		t.Fatal(err)
	}
	paths := contract["paths"].(map[string]any)
	for _, path := range []string{"/orquestacion/pedidos/validar", "/orquestacion/produccion/verificar", "/soa/services", "/soa/services/{name}", "/api/soa/v1/inventario/referencias/stock-hilos"} {
		if _, ok := paths[path]; !ok {
			t.Errorf("missing generated SOA contract %s", path)
		}
	}
	w = httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/soa/services/unknown", nil))
	if w.Code != http.StatusNotFound {
		t.Fatalf("unknown service status=%d", w.Code)
	}
}

func TestSOABusFailureAndContract(t *testing.T) {
	up := httptest.NewServer(http.NotFoundHandler())
	u, _ := url.Parse(up.URL)
	up.Close()
	h := newSOABus(strings.Repeat("t", 32), map[string]*url.URL{"crm": u})
	w := httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest("GET", "/clientes", nil))
	if w.Code != 503 || !strings.Contains(w.Body.String(), "service_unavailable") {
		t.Fatalf("failure: %d %s", w.Code, w.Body.String())
	}
	w = httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest("GET", "/no-service", nil))
	if w.Code != 404 {
		t.Fatal(w.Code)
	}
	var contract map[string]any
	if err := json.Unmarshal(soaOpenAPI, &contract); err != nil {
		t.Fatal(err)
	}
	paths := contract["paths"].(map[string]any)
	for key := range soaQueries {
		if _, ok := paths["/api/soa/v1/"+key]; !ok {
			t.Errorf("missing contract %s", key)
		}
	}
}

func TestSOATargetRejectsExternal(t *testing.T) {
	for _, raw := range []string{"https://example.com", "http://example.com", "http://user:pass@localhost:5101", "http://localhost:5101/path", "http://localhost:5101/?x=1"} {
		t.Setenv("SOA_URL_CRM", raw)
		if _, err := soaTarget("crm"); err == nil {
			t.Errorf("accepted %s", raw)
		}
	}
}

func TestSOATargetAllowsOnlyConfiguredDockerServiceNames(t *testing.T) {
	t.Setenv("SOA_URL_CRM", "http://crm:5101")
	if u, err := soaTarget("crm"); err != nil || u.Host != "crm:5101" {
		t.Fatalf("docker CRM target: url=%v err=%v", u, err)
	}
	t.Setenv("SOA_URL_CRM", "http://other-container:5101")
	if _, err := soaTarget("crm"); err == nil {
		t.Fatal("accepted an unregistered container host")
	}
	t.Setenv("SOA_URL_COMERCIO", "http://backend-ecommerce:8080")
	if u, err := soaTarget("comercio"); err != nil || u.Host != "backend-ecommerce:8080" {
		t.Fatalf("docker commerce target: url=%v err=%v", u, err)
	}
	t.Setenv("SOA_URL_COMERCIO", "http://api:8080")
	if u, err := soaTarget("comercio"); err != nil || u.Host != "api:8080" {
		t.Fatalf("existing VPS commerce target: url=%v err=%v", u, err)
	}
}

func TestSOABindHostDefaultsLoopbackAndAllowsExplicitPrivateContainerBinding(t *testing.T) {
	t.Setenv("SOA_BIND_HOST", "")
	t.Setenv("SOA_ALLOW_PRIVATE_BIND", "")
	if got, err := soaListenAddress("5000"); err != nil || got != "127.0.0.1:5000" {
		t.Fatalf("default bind address: got=%q err=%v", got, err)
	}
	t.Setenv("SOA_BIND_HOST", "0.0.0.0")
	if _, err := soaListenAddress("5000"); err == nil {
		t.Fatal("allowed public binding without explicit private-network opt-in")
	}
	t.Setenv("SOA_ALLOW_PRIVATE_BIND", "true")
	if got, err := soaListenAddress("5000"); err != nil || got != "0.0.0.0:5000" {
		t.Fatalf("container bind address: got=%q err=%v", got, err)
	}
}

func TestSOAClientAllowsOnlyPrivateDockerBusWithOptIn(t *testing.T) {
	token := strings.Repeat("a", 32)
	t.Setenv("SOA_ALLOW_PRIVATE_BIND", "")
	if _, err := newSOAServiceClient("crm", "http://esb:5000", token); err == nil {
		t.Fatal("allowed Docker ESB without private-network opt-in")
	}
	t.Setenv("SOA_ALLOW_PRIVATE_BIND", "true")
	if _, err := newSOAServiceClient("crm", "http://esb:5000", token); err != nil {
		t.Fatalf("rejected private Docker ESB: %v", err)
	}
	if _, err := newSOAServiceClient("crm", "http://example.com:5000", token); err == nil {
		t.Fatal("accepted an external ESB target")
	}
}

func TestSOAFormOriginSurvivesBus(t *testing.T) {
	token := strings.Repeat("a", 32)
	up := httptest.NewServer(erpSecurity(soaBoundary("crm", token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(204)
	}))))
	defer up.Close()
	u, _ := url.Parse(up.URL)
	h := erpSecurity(newSOABus(token, map[string]*url.URL{"crm": u}))
	for _, origin := range []string{"http://localhost:5000", "https://evil.invalid"} {
		r := httptest.NewRequest("POST", "http://localhost:5000/clientes/nuevo", strings.NewReader("nombre=demo"))
		r.Header.Set("Origin", origin)
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		want := 204
		if origin != "http://localhost:5000" {
			want = 403
		}
		if w.Code != want {
			t.Errorf("origin %s: got %d want %d", origin, w.Code, want)
		}
	}
}

func TestSOABusCommerceOwnsAuthentication(t *testing.T) {
	up := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(401) }))
	defer up.Close()
	u, _ := url.Parse(up.URL)
	h := soaBusSecurity(newSOABus(strings.Repeat("t", 32), map[string]*url.URL{"comercio": u}))
	// Machine-to-machine calls have no browser Origin; commerce must validate its token.
	w := httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest("POST", "/api/v1/admin/products", nil))
	if w.Code != 401 {
		t.Errorf("commerce authentication bypassed/blocked: %d", w.Code)
	}
}

func TestSOAPaginationRejectedBeforeDatabase(t *testing.T) {
	mux := http.NewServeMux()
	registerSOAEndpoints(mux, nil, "crm")
	for _, query := range []string{"limit=0", "limit=201", "limit=oops", "offset=-1", "offset=1000001", "offset=oops"} {
		w := httptest.NewRecorder()
		mux.ServeHTTP(w, httptest.NewRequest("GET", "/api/soa/v1/crm/clientes?"+query, nil))
		if w.Code != 400 {
			t.Errorf("%s status %d", query, w.Code)
		}
	}
}
