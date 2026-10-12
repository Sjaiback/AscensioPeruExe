package main

import (
	"database/sql"
	"fmt"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"
)

func purchaseTestForm() url.Values {
	return url.Values{"codigo_proveedor": {"P1"}, "moneda_codigo": {"PEN"}, "estado": {"PENDIENTE"}, "fecha_compra": {"2026-10-07"}, "item_categoria": {"EQUIPOS"}, "item_descripcion": {"Plancha de ropa"}, "item_cantidad": {"5"}, "item_unidad": {"UNIDAD"}, "item_precio": {"100.50"}, "item_hilo": {""}}
}

func TestPurchaseItemValidation(t *testing.T) {
	for _, tc := range []struct {
		key, value string
		valid      bool
	}{{"item_cantidad", "0", false}, {"item_cantidad", "-1", false}, {"item_cantidad", "NaN", false}, {"item_cantidad", "1.0001", false}, {"item_cantidad", "1,25", true}, {"item_precio", "", false}, {"item_precio", "-1", false}, {"item_precio", "10.555", false}, {"item_precio", "0", true}, {"item_categoria", "INVALIDO", false}, {"item_descripcion", "", false}, {"item_unidad", "", false}} {
		t.Run(tc.key+tc.value, func(t *testing.T) {
			f := purchaseTestForm()
			f.Set(tc.key, tc.value)
			_, err := purchaseItemsFromForm(f)
			if (err == nil) != tc.valid {
				t.Fatalf("valid=%v err=%v", tc.valid, err)
			}
		})
	}
	f := purchaseTestForm()
	f.Del("item_precio")
	if _, err := purchaseItemsFromForm(f); err == nil {
		t.Fatal("mismatched arrays accepted")
	}
}

func TestPurchaseItemsDatabase(t *testing.T) {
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
	schema := fmt.Sprintf("erp_purchase_items_test_%d", time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DROP SCHEMA " + schema + " CASCADE")
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec(`CREATE TABLE proveedores(codigo_proveedor TEXT PRIMARY KEY,razon_social_nombres TEXT);
 CREATE TABLE monedas(codigo TEXT PRIMARY KEY,nombre TEXT);
 CREATE TABLE unidades_medida(codigo TEXT PRIMARY KEY,nombre TEXT);
 CREATE TABLE compras(codigo_compra TEXT PRIMARY KEY,codigo_proveedor TEXT REFERENCES proveedores,fecha_compra DATE,moneda_codigo TEXT REFERENCES monedas,estado TEXT,observaciones TEXT);
 CREATE TABLE hilos_catalogo(codigo_hilo TEXT PRIMARY KEY,codigo_proveedor TEXT REFERENCES proveedores,nombre TEXT,medida_original TEXT,medida TEXT,composicion TEXT);
 CREATE TABLE compra_materias_detalle(id BIGSERIAL PRIMARY KEY,codigo_compra TEXT REFERENCES compras,codigo_hilo TEXT REFERENCES hilos_catalogo,cantidad_kg NUMERIC(14,3),precio_kg NUMERIC(14,4),recibido_kg NUMERIC(14,3) DEFAULT 0);
 INSERT INTO proveedores VALUES('P1','Proveedor 1'),('P2','Proveedor 2');
 INSERT INTO monedas VALUES('USD','Dólar'),('PEN','Sol');
 INSERT INTO unidades_medida VALUES('KG','Kilogramo'),('UNIDAD','Unidad');
 INSERT INTO hilos_catalogo VALUES('H1','P1','Hilo 1','NM 2/16','2/16','Alpaca');`)
	if err != nil {
		t.Fatal(err)
	}
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{db: &RebindDB{db}, tpl: tpl}
	for i := 0; i < 2; i++ {
		if _, err = app.db.Exec(purchaseItemsDDL); err != nil {
			t.Fatal(err)
		}
	}
	f := purchaseTestForm()
	post := func(code string) *httptest.ResponseRecorder {
		req := httptest.NewRequest("POST", "/compras/nuevo", strings.NewReader(f.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		req.SetPathValue("id", code)
		w := httptest.NewRecorder()
		app.savePurchaseItemsForm(w, req, code == "")
		return w
	}
	w := post("")
	if w.Code != 303 || w.Header().Get("Location") != "/compras/COM-001" {
		t.Fatalf("save: %d %s", w.Code, w.Body.String())
	}
	var subtotal string
	if err = app.db.QueryRow("SELECT (cantidad*precio_unitario)::numeric(14,2)::text FROM compra_articulos_detalle WHERE codigo_compra='COM-001'").Scan(&subtotal); err != nil || subtotal != "502.50" {
		t.Fatalf("subtotal=%s err=%v", subtotal, err)
	}
	f.Set("item_cantidad", "6")
	w = post("COM-001")
	if w.Code != 303 {
		t.Fatal(w.Body.String())
	}
	f.Set("item_categoria", "HILOS")
	f.Set("item_hilo", "H1")
	f.Set("item_unidad", "KG")
	f.Set("moneda_codigo", "USD")
	w = post("")
	if w.Code != 303 || w.Header().Get("Location") != "/compras/COM-002" {
		t.Fatalf("yarn save: %d %s", w.Code, w.Body.String())
	}
	var count int
	if err = app.db.QueryRow("SELECT count(*) FROM compra_materias_detalle WHERE codigo_compra='COM-002' AND recibido_kg=0").Scan(&count); err != nil || count != 1 {
		t.Fatal("yarn was not saved as unreceived", err)
	}
	f.Set("codigo_proveedor", "P2")
	w = post("")
	if w.Code != 200 || !strings.Contains(w.Body.String(), "no pertenece") {
		t.Fatalf("provider mismatch: %d %s", w.Code, w.Body.String())
	}
	if err = app.db.QueryRow("SELECT count(*) FROM compras").Scan(&count); err != nil || count != 2 {
		t.Fatal("invalid line created purchase", err)
	}
	w = post("COM-002")
	if w.Code != 200 || !strings.Contains(w.Body.String(), "No cambies proveedor") {
		t.Fatal("existing yarn provider protection lost")
	}
	f = purchaseTestForm()
	f.Set("item_precio", "-5")
	w = post("COM-001")
	if w.Code != 200 || !strings.Contains(w.Body.String(), "precio unitario") {
		t.Fatal("invalid price accepted")
	}
	if err = app.db.QueryRow("SELECT cantidad::text FROM compra_articulos_detalle WHERE codigo_compra='COM-001'").Scan(&subtotal); err != nil || subtotal != "6.000" {
		t.Fatal("invalid edit changed quantity", err)
	}
}
