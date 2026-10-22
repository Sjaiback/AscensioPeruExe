package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func TestSOAReferencesTravelThroughBus(t *testing.T) {
	token := strings.Repeat("s", 32)
	var calls atomic.Int32
	upstream := httptest.NewServer(soaBoundary("crm", token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls.Add(1)
		if r.URL.Path != "/api/soa/v1/crm/referencias/clientes" || r.Header.Get("X-SOA-Caller") != "pedidos" {
			t.Error("lost consumer or route")
		}
		if r.Header.Get("X-Request-ID") == "" {
			t.Error("missing correlation")
		}
		soaJSON(w, 200, map[string]any{"data": []map[string]any{{"codigo": "C-1", "nombre": "Cliente de prueba"}}, "limit": 200, "offset": 0})
	})))
	defer upstream.Close()
	target, _ := url.Parse(upstream.URL)
	bus := httptest.NewServer(newSOABus(token, map[string]*url.URL{"crm": target}))
	defer bus.Close()
	client, err := newSOAServiceClient("pedidos", bus.URL, token)
	if err != nil {
		t.Fatal(err)
	}
	// No DB at all: this must use HTTP, and never a hidden SQL fallback.
	app := &App{soa: client}
	rows, err := app.referenceRows(httptest.NewRequest("GET", "/pedidos/nuevo", nil), "crm/referencias/clientes", nil)
	if err != nil || len(rows) != 1 || strVal(rows[0]["nombre"]) != "Cliente de prueba" || calls.Load() != 1 {
		t.Fatalf("rows=%v calls=%d err=%v", rows, calls.Load(), err)
	}
	resp, err := http.Get(bus.URL + "/api/soa/v1/crm/referencias/clientes")
	if err != nil {
		t.Fatal(err)
	}
	resp.Body.Close()
	if resp.StatusCode != 401 || calls.Load() != 1 {
		t.Fatal("browser reached private reference contract")
	}
}

func TestSOAClientPaginationAndFailures(t *testing.T) {
	token := strings.Repeat("s", 32)
	t.Run("all pages", func(t *testing.T) {
		var calls atomic.Int32
		server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			calls.Add(1)
			offset := atoiDef(r.URL.Query().Get("offset"), -1)
			rows := []map[string]any{}
			if offset == 0 {
				for n := 0; n < 200; n++ {
					rows = append(rows, map[string]any{"codigo": itoa(n), "nombre": "Cliente"})
				}
			} else if offset == 200 {
				rows = append(rows, map[string]any{"codigo": "200", "nombre": "Último"})
			} else {
				t.Error("bad pagination")
			}
			soaJSON(w, 200, map[string]any{"data": rows, "limit": 200, "offset": offset})
		}))
		defer server.Close()
		client, _ := newSOAServiceClient("pedidos", server.URL, token)
		rows, err := client.read(context.Background(), "crm/referencias/clientes", nil)
		if err != nil || len(rows) != 201 || calls.Load() != 2 {
			t.Fatalf("rows=%d calls=%d err=%v", len(rows), calls.Load(), err)
		}
	})
	for _, body := range []string{`{}`, `{"data":null,"limit":200,"offset":0}`, `{"data":[],"limit":100,"offset":0}`, `{"data":[],"limit":200,"offset":1}`, `{"data":[],"limit":200,"offset":0} {}`} {
		t.Run(body, func(t *testing.T) {
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { fmt.Fprint(w, body) }))
			defer server.Close()
			client, _ := newSOAServiceClient("pedidos", server.URL, token)
			if _, err := client.read(context.Background(), "crm/referencias/clientes", nil); err == nil {
				t.Fatal("malformed contract silently accepted")
			}
		})
	}
	t.Run("unavailable no fallback", func(t *testing.T) {
		server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(503) }))
		defer server.Close()
		client, _ := newSOAServiceClient("pedidos", server.URL, token)
		app := &App{soa: client}
		if _, err := app.referenceRows(httptest.NewRequest("GET", "/pedidos", nil), "crm/referencias/clientes", nil); err == nil {
			t.Fatal("expected dependency error")
		}
	})
	t.Run("redirect not followed", func(t *testing.T) {
		server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { http.Redirect(w, r, "http://example.invalid", 302) }))
		defer server.Close()
		client, _ := newSOAServiceClient("pedidos", server.URL, token)
		if _, err := client.read(context.Background(), "crm/referencias/clientes", nil); err == nil {
			t.Fatal("redirect accepted")
		}
	})
}

func TestSOAReferenceContractValidation(t *testing.T) {
	body, err := soaContractDocument()
	if err != nil {
		t.Fatal(err)
	}
	var spec map[string]any
	if err = json.Unmarshal(body, &spec); err != nil {
		t.Fatal(err)
	}
	paths := spec["paths"].(map[string]any)
	for resource := range soaReferenceContracts {
		if _, ok := paths["/api/soa/v1/"+resource]; !ok {
			t.Fatal("missing reference contract", resource)
		}
	}
	if _, ok := paths[soaReceiptPath]; !ok {
		t.Fatal("missing receipt command contract")
	}
	if _, ok := paths["/api/soa/v1/{service}/referencias/{resource}"]; ok {
		t.Fatal("generic route still advertised")
	}
	for _, tc := range []struct {
		resource string
		q        url.Values
	}{
		{"crm/referencias/clientes", url.Values{"sql": {"SELECT *"}}},
		{"inventario/referencias/reservas-pedido", nil},
		{"pagos/referencias/pagos-pedido", url.Values{"pedido": {"P"}, "codigo": {"X"}}},
		{"crm/referencias/clientes", url.Values{"codigo": {strings.Repeat("x", 129)}}},
	} {
		if _, _, err := soaReferenceQuery(tc.resource, tc.q); err == nil {
			t.Fatalf("accepted invalid filter %v", tc)
		}
	}
	q, args, err := soaReferenceQuery("crm/referencias/clientes", url.Values{"codigo": {"' OR 1=1 --"}})
	if err != nil || strings.Contains(q, "OR 1=1") || len(args) != 1 {
		t.Fatal("value interpolated into SQL")
	}
	for _, base := range []string{"http://example.com", "https://localhost", "http://localhost:5000/path", "http://x:y@localhost:5000"} {
		if _, err := newSOAServiceClient("pedidos", base, strings.Repeat("s", 32)); err == nil {
			t.Fatal("unsafe bus accepted", base)
		}
	}
}

func TestSOAOrderSaveStopsBeforeSQLOnDependencyFailure(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(503) }))
	defer server.Close()
	client, _ := newSOAServiceClient("pedidos", server.URL, strings.Repeat("s", 32))
	app := &App{soa: client} // nil database proves no local write/fallback occurs.
	f := url.Values{"codigo_pedido": {"PED-TEST"}, "codigo_cliente": {"C1"}, "moneda_codigo": {"PEN"}}
	r := httptest.NewRequest("POST", "/pedidos/nuevo", strings.NewReader(f.Encode()))
	r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	w := httptest.NewRecorder()
	app.hPedidoNuevoSave(w, r)
	if w.Code != 503 {
		t.Fatalf("status=%d body=%s", w.Code, w.Body.String())
	}
}

// Optional PostgreSQL integration: only a randomly named disposable schema.
// Intentionally contains NO clientes, productos, trabajadores, pagos or stock tables.
func TestSOAOrdersWithoutForeignTables(t *testing.T) {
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
	schema := fmt.Sprintf("soa_order_isolation_test_%d", time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DROP SCHEMA " + schema + " CASCADE")
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec(`CREATE TABLE pedidos(codigo_pedido TEXT PRIMARY KEY,fecha_hora_recepcion TEXT,codigo_cliente TEXT,canal_ingreso TEXT,vendedor_responsable TEXT,moneda_codigo TEXT,condicion_pago TEXT,incoterm TEXT,fecha_entrega_prevista TEXT,estado TEXT);
	CREATE TABLE pedido_detalle(codigo_pedido TEXT,item INT,codigo_producto TEXT,descripcion TEXT,cantidad NUMERIC,unidad_codigo TEXT,precio_unitario NUMERIC);
	CREATE TABLE despachos(codigo_pedido TEXT,fecha_despacho TEXT);
	CREATE TABLE web_pedidos(codigo_pedido TEXT);
	INSERT INTO pedidos VALUES('PED-TEST','2026-10-16 10:00:00','C1','CORREO','T1','PEN','','','','COTIZADO');
	INSERT INTO pedido_detalle VALUES('PED-TEST',1,'P1','',1,'UNIDAD',100);`)
	if err != nil {
		t.Fatal(err)
	}
	token := strings.Repeat("s", 32)
	up := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		rows := []map[string]any{}
		for resource, entry := range map[string]map[string]any{
			"clientes": {"codigo": "C1", "nombre": "Cliente remoto"}, "trabajadores": {"codigo": "T1", "nombre": "Vendedor remoto", "estado_actual": "TRABAJA"},
			"productos": {"codigo": "P1", "nombre": "Poncho remoto"}, "monedas": {"codigo": "PEN", "nombre": "Sol"}, "unidades": {"codigo": "UNIDAD", "nombre": "Unidad"},
		} {
			if strings.HasSuffix(r.URL.Path, "/"+resource) {
				rows = append(rows, entry)
			}
		}
		soaJSON(w, 200, map[string]any{"data": rows, "limit": 200, "offset": atoiDef(r.URL.Query().Get("offset"), 0)})
	}))
	defer up.Close()
	target, _ := url.Parse(up.URL)
	bus := httptest.NewServer(newSOABus(token, map[string]*url.URL{"crm": target, "catalogo": target, "personal": target, "inventario": target, "pagos": target}))
	defer bus.Close()
	client, _ := newSOAServiceClient("pedidos", bus.URL, token)
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{db: &RebindDB{DB: db}, tpl: tpl, soa: client}
	for _, tc := range []struct {
		path, id string
		handler  http.HandlerFunc
	}{
		{"/pedidos", "", app.hPedidosList}, {"/pedidos/nuevo", "", app.hPedidoNuevoForm},
		{"/pedidos/PED-TEST", "PED-TEST", app.hPedidoDetail}, {"/pedidos/PED-TEST/editar", "PED-TEST", app.hPedidoEditForm},
	} {
		r := httptest.NewRequest("GET", tc.path, nil)
		r.SetPathValue("id", tc.id)
		w := httptest.NewRecorder()
		tc.handler(w, r)
		if w.Code != 200 || !strings.Contains(w.Body.String(), "Cliente remoto") {
			t.Fatalf("%s status=%d body=%s", tc.path, w.Code, w.Body.String())
		}
	}
	f := url.Values{"codigo_pedido": {"PED-SAVE"}, "codigo_cliente": {"C1"}, "moneda_codigo": {"PEN"}, "productos": {"P1"}, "cantidad": {"2"}, "unidad": {"UNIDAD"}, "precio": {"100"}}
	r := httptest.NewRequest("POST", "/pedidos/nuevo", strings.NewReader(f.Encode()))
	r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	w := httptest.NewRecorder()
	app.hPedidoNuevoSave(w, r)
	if w.Code != 303 {
		t.Fatalf("save: %d %s", w.Code, w.Body.String())
	}
	var count int
	if err = db.QueryRow(`SELECT COUNT(*) FROM pedidos WHERE codigo_pedido='PED-SAVE'`).Scan(&count); err != nil || count != 1 {
		t.Fatal("order not persisted", err)
	}
}
