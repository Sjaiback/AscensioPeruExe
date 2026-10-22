package main

import (
	"database/sql"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"
)

func TestSOAReferenceConsumerGrants(t *testing.T) {
	for _, tc := range []struct {
		resource, caller string
		allowed          bool
	}{
		{"crm/referencias/clientes", "pedidos", true},
		{"catalogo/referencias/paises", "crm", true},
		{"personal/referencias/trabajadores", "crm", true},
		{"pedidos/referencias/historial-cliente", "crm", true},
		{"pedidos/referencias/historial-cliente", "pedidos", false},
		{"catalogo/referencias/codigos-cliente", "crm", true},
		{"crm/referencias/clientes", "personal", false},
		{"pagos/referencias/pagos-pedido", "crm", false},
		{"catalogo/referencias/paises", "", false},
	} {
		if got := soaReferenceAllowed(tc.resource, tc.caller); got != tc.allowed {
			t.Fatalf("resource=%s caller=%s allowed=%v", tc.resource, tc.caller, got)
		}
	}
	for _, tc := range []struct {
		resource string
		q        url.Values
	}{
		{"pedidos/referencias/historial-cliente", nil},
		{"pedidos/referencias/historial-cliente", url.Values{"pedido": {"P"}}},
		{"pedidos/referencias/historial-cliente", url.Values{"cliente": {"C"}, "codigo": {"X"}}},
		{"catalogo/referencias/codigos-cliente", url.Values{"cliente": {strings.Repeat("x", 129)}}},
	} {
		if _, _, err := soaReferenceQuery(tc.resource, tc.q); err == nil {
			t.Fatal("unexpected filter accepted", tc)
		}
	}
	q, args, err := soaReferenceQuery("pedidos/referencias/historial-cliente", url.Values{"cliente": {"C1"}})
	if err != nil || len(args) != 1 || !strings.Contains(q, "WHERE p.codigo_cliente=?") {
		t.Fatalf("query=%s args=%v err=%v", q, args, err)
	}
}

func TestSOACRMDeleteFailsClosed(t *testing.T) {
	token := strings.Repeat("t", 32)
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(503) }))
	defer upstream.Close()
	target, _ := url.Parse(upstream.URL)
	bus := httptest.NewServer(newSOABus(token, map[string]*url.URL{"pedidos": target}))
	defer bus.Close()
	client, _ := newSOAServiceClient("crm", bus.URL, token)
	app := &App{soa: client} // Deliberately no DB: a failure must prevent deletion.
	r := httptest.NewRequest("POST", "/clientes/C1/eliminar", nil)
	r.SetPathValue("id", "C1")
	w := httptest.NewRecorder()
	app.hClienteDelete(w, r)
	if w.Code != 503 {
		t.Fatal("dependency failure did not block delete", w.Code, w.Body.String())
	}
}

// Only CRM tables exist in this schema. Other domains are served by HTTP.
func TestSOACRMWithoutForeignTables(t *testing.T) {
	dsn := os.Getenv("ERP_TEST_DSN")
	if dsn == "" {
		t.Skip("ERP_TEST_DSN not configured")
	}
	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	db.SetMaxOpenConns(1)
	schema := fmt.Sprintf("soa_crm_isolation_test_%d", time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DROP SCHEMA " + schema + " CASCADE")
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec(`CREATE TABLE clientes(codigo_cliente TEXT PRIMARY KEY,nombre_cliente TEXT,perfil_cliente TEXT,mercado_pais_destino TEXT,moneda_habitual TEXT,responsable_comercial_interno TEXT);
	CREATE VIEW vw_clientes_identidad AS SELECT * FROM clientes;
	CREATE TABLE cliente_contactos(codigo_cliente TEXT,nombre TEXT,correo TEXT,telefono TEXT,es_principal INT);
	CREATE TABLE cliente_direcciones(id_direccion INT,codigo_cliente TEXT,tipo_direccion TEXT,es_vigente INT,direccion TEXT,ciudad TEXT);
	CREATE TABLE cliente_fechas_importantes(codigo_cliente TEXT,fecha TEXT);
	CREATE TABLE cliente_productos_interes(codigo_cliente TEXT);
	INSERT INTO clientes VALUES('C1','Cliente propio','B2C','PE','PEN','T1');`)
	if err != nil {
		t.Fatal(err)
	}
	token := strings.Repeat("t", 32)
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		rows := []map[string]any{}
		switch {
		case strings.HasSuffix(r.URL.Path, "/paises"):
			rows = append(rows, map[string]any{"codigo": "PE", "nombre": "Perú remoto"})
		case strings.HasSuffix(r.URL.Path, "/monedas"):
			rows = append(rows, map[string]any{"codigo": "PEN", "nombre": "Sol remoto"})
		case strings.HasSuffix(r.URL.Path, "/trabajadores"):
			rows = append(rows, map[string]any{"codigo": "T1", "nombre": "Responsable remoto", "estado_actual": "TRABAJA"})
		case strings.HasSuffix(r.URL.Path, "/historial-cliente"):
			if r.URL.Query().Get("cliente") != "C1" {
				t.Error("client filter missing")
			}
			rows = append(rows, map[string]any{"codigo_pedido": "PED-REMOTO", "fecha_pedido": "2026-10-19", "estado": "COTIZADO", "total": "100.00"})
		}
		soaJSON(w, 200, map[string]any{"data": rows, "limit": 200, "offset": 0})
	}))
	defer upstream.Close()
	target, _ := url.Parse(upstream.URL)
	bus := httptest.NewServer(newSOABus(token, map[string]*url.URL{"catalogo": target, "personal": target, "pedidos": target}))
	defer bus.Close()
	client, _ := newSOAServiceClient("crm", bus.URL, token)
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{db: &RebindDB{DB: db}, tpl: tpl, soa: client}
	for _, tc := range []struct {
		path, id, want string
		handler        http.HandlerFunc
	}{
		{"/clientes", "", "Cliente propio", app.hClientesList},
		{"/clientes/nuevo", "", "Perú remoto", app.hClienteNuevoForm},
		{"/clientes/C1", "C1", "PED-REMOTO", app.hClienteDetail},
		{"/clientes/C1/editar", "C1", "Perú remoto", app.hClienteEditForm},
	} {
		r := httptest.NewRequest("GET", tc.path, nil)
		r.SetPathValue("id", tc.id)
		w := httptest.NewRecorder()
		tc.handler(w, r)
		if w.Code != 200 || !strings.Contains(w.Body.String(), tc.want) {
			t.Fatalf("%s status=%d body=%s", tc.path, w.Code, w.Body.String())
		}
	}
}
