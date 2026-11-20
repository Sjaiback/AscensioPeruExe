package main

import (
	"context"
	"crypto/rand"
	"crypto/subtle"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"log"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"sort"
	"strings"
	"time"
)

// One deployable process per business capability, sharing the legacy code kernel.
// Data ownership is NOT isolated yet. Do not present this as database-per-service.
var soaPorts = map[string]string{
	"portal": "5100", "crm": "5101", "catalogo": "5102", "inventario": "5103",
	"compras": "5104", "pedidos": "5105", "pagos": "5106", "personal": "5107",
	"orquestador": "5108",
	"comercio":    "8080",
}

func validSOAService(name string) bool { _, ok := soaPorts[name]; return ok && name != "comercio" }

func soaServiceRoutes(name string) []string {
	for owner, routes := range map[string][]string{
		"portal": {"/", "/login", "/auditoria"},
		"crm":    {"/clientes"}, "catalogo": {"/productos"},
		"inventario": {"/inventario", "/lotes", "/stock-productos"},
		"compras":    {"/compras", "/proveedores"}, "pedidos": {"/pedidos"},
		"pagos": {"/pagos"}, "personal": {"/trabajadores", "/roles", "/incidentes"},
		"orquestador": {"/orquestacion/pedidos/validar", "/orquestacion/produccion/verificar"},
		"comercio":    {"/api/v1/*"},
	} {
		if owner == name {
			return routes
		}
	}
	return nil
}

// The ESB registry is the single source of service endpoints. Callers use the
// stable bus URL and service contracts; only the bus resolves process targets.
func soaDiscoveredService(name string, targets map[string]*url.URL, token string, transport *http.Transport) (map[string]any, bool) {
	target, ok := targets[name]
	if !ok {
		return nil, false
	}
	path := "/internal/health"
	if name == "comercio" {
		path = "/api/v1/products"
	}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, strings.TrimRight(target.String(), "/")+path, nil)
	if name != "comercio" {
		req.Header.Set("X-SOA-Token", token)
	}
	client := &http.Client{Timeout: 2 * time.Second, Transport: transport, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	resp, err := client.Do(req)
	status := "unavailable"
	if err == nil {
		resp.Body.Close()
		if resp.StatusCode == http.StatusOK {
			status = "healthy"
		}
	}
	return map[string]any{
		"name": name, "endpoint": target.String(), "protocol": "HTTP/REST",
		"health_endpoint": strings.TrimRight(target.String(), "/") + path,
		"status":          status, "routes": soaServiceRoutes(name),
	}, true
}

func soaOwner(path string) string {
	if path == "/api/erp/voice" {
		return "portal"
	}
	if path == "/api/erp/chat" || path == "/api/erp/live-token" {
		return "portal"
	}
	if strings.HasPrefix(path, "/api/soa/v1/") {
		name := strings.Split(strings.TrimPrefix(path, "/api/soa/v1/"), "/")[0]
		if validSOAService(name) {
			return name
		}
		return ""
	}
	first := strings.Split(strings.TrimPrefix(path, "/"), "/")[0]
	switch first {
	case "orquestacion":
		return "orquestador"
	case "clientes":
		return "crm"
	case "productos":
		return "catalogo"
	case "inventario", "lotes", "stock-productos":
		return "inventario"
	case "compras", "proveedores":
		return "compras"
	case "pedidos":
		return "pedidos"
	case "pagos":
		return "pagos"
	case "trabajadores", "roles", "incidentes":
		return "personal"
	case "login", "logout", "cuenta", "usuarios", "auditoria":
		return "portal"
	case "assets":
		if path == "/assets/composition-editor.js" {
			return "catalogo"
		}
		return "comercio"
	case "api", "cliente-acceso", "index.php":
		return "comercio"
	case "":
		return "portal"
	default:
		return ""
	}
}

func soaJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(value)
}

func soaBoundary(service, token string, next http.Handler) http.Handler {
	if service == "" {
		return next
	} // Explicit backwards-compatible monolith mode.
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if subtle.ConstantTimeCompare([]byte(r.Header.Get("X-SOA-Token")), []byte(token)) != 1 {
			soaJSON(w, 401, map[string]string{"error": "unauthorized_service"})
			return
		}
		if r.URL.Path != "/internal/health" && soaOwner(r.URL.Path) != service {
			soaJSON(w, 404, map[string]string{"error": "route_not_owned", "service": service})
			return
		}
		w.Header().Set("X-SOA-Service", service)
		ctx := context.WithValue(r.Context(), soaRequestIDKey{}, r.Header.Get("X-Request-ID"))
		next.ServeHTTP(w, r.WithContext(ctx))
	})
}

func soaTarget(name string) (*url.URL, error) {
	raw := os.Getenv("SOA_URL_" + strings.ToUpper(name))
	if raw == "" {
		raw = "http://127.0.0.1:" + soaPorts[name]
	}
	u, err := url.Parse(raw)
	if err != nil || u.Scheme != "http" || u.User != nil || u.RawQuery != "" || u.Fragment != "" || (u.Path != "" && u.Path != "/") {
		return nil, fmt.Errorf("SOA_URL_%s debe ser HTTP sin credenciales, ruta ni parámetros", strings.ToUpper(name))
	}
	host := strings.ToLower(u.Hostname())
	loopback := host == "127.0.0.1" || host == "localhost" || host == "::1"
	composeName := name
	if name == "comercio" {
		if (host == "backend-ecommerce" || host == "api") && u.Port() == soaPorts[name] {
			return u, nil
		}
		composeName = "backend-ecommerce"
	}
	privateComposeTarget := host == composeName && u.Port() == soaPorts[name]
	if !loopback && !privateComposeTarget {
		return nil, fmt.Errorf("SOA_URL_%s debe apuntar a loopback o al nombre privado del servicio en Docker", strings.ToUpper(name))
	}
	return u, nil
}

func soaListenAddress(port string) (string, error) {
	host := strings.TrimSpace(os.Getenv("SOA_BIND_HOST"))
	if host == "" {
		host = "127.0.0.1"
	}
	if host != "127.0.0.1" && host != "::1" && !(host == "0.0.0.0" && os.Getenv("SOA_ALLOW_PRIVATE_BIND") == "true") {
		return "", fmt.Errorf("SOA_BIND_HOST solo permite loopback o 0.0.0.0 en una red privada autorizada")
	}
	return net.JoinHostPort(host, port), nil
}

func newSOABus(token string, targets map[string]*url.URL) http.Handler {
	transport := &http.Transport{Proxy: nil, MaxIdleConns: 100, IdleConnTimeout: 60 * time.Second, ResponseHeaderTimeout: 35 * time.Second}
	proxies := map[string]http.Handler{}
	for name, target := range targets {
		service, destination := name, target
		proxy := &httputil.ReverseProxy{
			Rewrite: func(pr *httputil.ProxyRequest) {
				pr.SetURL(destination)
				// Preserve the public host for the existing same-origin form protection.
				// The ESB has already validated Origin before forwarding the request.
				pr.Out.Host = pr.In.Host
				pr.SetXForwarded()
				pr.Out.Header.Del("X-SOA-Token")
				pr.Out.Header.Del("X-ERP-User")
				pr.Out.Header.Del("X-ERP-Role")
				if session, ok := erpSessionFromContext(pr.In.Context()); ok {
					// Identidad ya validada por el portero: los servicios la usan para auditar.
					pr.Out.Header.Set("X-ERP-User", session.User)
					pr.Out.Header.Set("X-ERP-Role", session.Role)
				}
				if service != "comercio" {
					pr.Out.Header.Set("X-SOA-Token", token)
				}
				pr.Out.Header.Set("X-Request-ID", pr.In.Header.Get("X-Request-ID"))
			},
			Transport:      transport,
			ModifyResponse: func(resp *http.Response) error { resp.Header.Del("X-SOA-Token"); return nil },
			ErrorHandler: func(w http.ResponseWriter, r *http.Request, err error) {
				log.Printf("soa request=%s service=%s upstream_unavailable", r.Header.Get("X-Request-ID"), service)
				soaJSON(w, 503, map[string]string{"error": "service_unavailable", "service": service, "request_id": r.Header.Get("X-Request-ID")})
			},
		}
		proxies[name] = proxy
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		idBytes := make([]byte, 16)
		if _, err := rand.Read(idBytes); err != nil {
			http.Error(w, "No se pudo crear correlación", 500)
			return
		}
		id := hex.EncodeToString(idBytes)
		caller := "browser"
		parent := ""
		if soaPrivateRPC(r.URL.Path) {
			if subtle.ConstantTimeCompare([]byte(r.Header.Get("X-SOA-Token")), []byte(token)) != 1 || !validSOAService(r.Header.Get("X-SOA-Caller")) {
				soaJSON(w, http.StatusUnauthorized, map[string]string{"error": "unauthorized_consumer"})
				return
			}
			caller = r.Header.Get("X-SOA-Caller")
			candidate := r.Header.Get("X-Request-ID")
			if decoded, err := hex.DecodeString(candidate); err == nil && len(decoded) == 16 {
				parent = candidate
			}
		} else {
			r.Header.Del("X-SOA-Caller")
		}
		r.Header.Set("X-Request-ID", id) // Never trust caller-supplied correlation IDs.
		w.Header().Set("X-Request-ID", id)
		if (r.URL.Path == "/soa/services" || strings.HasPrefix(r.URL.Path, "/soa/services/")) && r.Method == http.MethodGet {
			name := strings.TrimPrefix(r.URL.Path, "/soa/services/")
			if name != r.URL.Path {
				service, ok := soaDiscoveredService(name, targets, token, transport)
				if !ok {
					soaJSON(w, http.StatusNotFound, map[string]string{"error": "service_not_found"})
					return
				}
				soaJSON(w, http.StatusOK, service)
				return
			}
			services := make([]map[string]any, 0, len(targets))
			type discoveryResult struct {
				service map[string]any
				ok      bool
			}
			results := make(chan discoveryResult, len(targets))
			for name := range targets {
				go func(name string) {
					service, ok := soaDiscoveredService(name, targets, token, transport)
					results <- discoveryResult{service, ok}
				}(name)
			}
			for range targets {
				result := <-results
				if result.ok {
					services = append(services, result.service)
				}
			}
			sort.Slice(services, func(i, j int) bool { return services[i]["name"].(string) < services[j]["name"].(string) })
			soaJSON(w, 200, map[string]any{"architecture": "SOA transitional / shared legacy database", "discovery": "ESB static registry with health probes", "services": services})
			return
		}
		if r.URL.Path == "/soa/openapi.json" && r.Method == http.MethodGet {
			serveSOAContract(w)
			return
		}
		if r.URL.Path == "/soa/health" && r.Method == http.MethodGet {
			ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
			defer cancel()
			type result struct {
				name    string
				healthy bool
			}
			results := make(chan result, len(targets))
			client := &http.Client{Timeout: 2 * time.Second, Transport: transport, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
			for name, target := range targets {
				go func(name string, target *url.URL) {
					path := "/internal/health"
					if name == "comercio" {
						path = "/api/v1/products"
					}
					req, _ := http.NewRequestWithContext(ctx, "GET", strings.TrimRight(target.String(), "/")+path, nil)
					if name != "comercio" {
						req.Header.Set("X-SOA-Token", token)
					}
					resp, err := client.Do(req)
					ok := err == nil
					if resp != nil {
						ok = ok && resp.StatusCode == 200
						resp.Body.Close()
					}
					results <- result{name, ok}
				}(name, target)
			}
			status := 200
			checks := map[string]bool{}
			for range targets {
				item := <-results
				checks[item.name] = item.healthy
				if !item.healthy {
					status = 503
				}
			}
			soaJSON(w, status, map[string]any{"services": checks, "database_isolation": false})
			return
		}
		name := soaOwner(r.URL.Path)
		log.Printf("soa request=%s parent=%s caller=%s target=%s method=%s path=%q", id, parent, caller, name, r.Method, r.URL.Path)
		proxy, ok := proxies[name]
		if !ok {
			soaJSON(w, 404, map[string]string{"error": "unknown_route"})
			return
		}
		ctx, cancel := context.WithTimeout(r.Context(), 40*time.Second)
		defer cancel()
		// No automatic retries: legacy commands do not all provide idempotency.
		proxy.ServeHTTP(w, r.WithContext(ctx))
	})
}

func runSOABus() error {
	token := os.Getenv("SOA_INTERNAL_TOKEN")
	if len(token) < 32 {
		return fmt.Errorf("SOA_INTERNAL_TOKEN requiere al menos 32 caracteres")
	}
	targets := map[string]*url.URL{}
	for name := range soaPorts {
		u, err := soaTarget(name)
		if err != nil {
			return err
		}
		targets[name] = u
	}
	port := os.Getenv("PORT")
	if port == "" {
		port = "5000"
	}
	addr, err := soaListenAddress(port)
	if err != nil {
		return err
	}
	log.Printf("ESB HTTP en %s; base legacy compartida", addr)
	server := &http.Server{Addr: addr, Handler: erpAuthGate(soaBusSecurity(newSOABus(token, targets))), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 35 * time.Second, WriteTimeout: 45 * time.Second, IdleTimeout: 60 * time.Second}
	return server.ListenAndServe()
}

func soaBusSecurity(next http.Handler) http.Handler {
	forms := erpSecurity(next)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// Commerce owns its CORS, sessions and publication token. ERP's same-origin
		// form policy must not reject legitimate storefront or server-to-server API calls.
		if soaOwner(r.URL.Path) == "comercio" || soaPrivateRPC(r.URL.Path) {
			next.ServeHTTP(w, r)
			return
		}
		forms.ServeHTTP(w, r)
	})
}

func soaPrivateRPC(path string) bool {
	return strings.HasPrefix(path, "/api/soa/v1/") && (strings.Contains(path, "/referencias/") || strings.Contains(path, "/commands/"))
}

// Only authenticated internal commands bypass browser form Origin checks.
// The boundary executes first and the command handler authorizes its caller.
func soaServiceHandler(service, token string, mux http.Handler) http.Handler {
	forms := erpSecurity(mux)
	return soaBoundary(service, token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if service != "" && soaPrivateRPC(r.URL.Path) {
			mux.ServeHTTP(w, r)
			return
		}
		forms.ServeHTTP(w, r)
	}))
}
