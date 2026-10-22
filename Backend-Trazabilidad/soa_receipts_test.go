package main

import (
	"context"
	"database/sql"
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

func receiptTestCommand() soaReceipt {
	return soaReceipt{ID: strings.Repeat("ab", 16), Compra: "COM-T", Item: 1, Hilo: "H1", Proveedor: "PV1", KG: "2.500", Ubicacion: "MP1", Color: "Rojo"}
}

func TestSOAReceiptValidation(t *testing.T) {
	valid := receiptTestCommand()
	if err := valid.validate(); err != nil {
		t.Fatal(err)
	}
	for _, value := range []string{"0.000", "-1.000", "NaN", "2.5555", "2.5"} {
		cmd := valid
		cmd.KG = value
		if cmd.validate() == nil {
			t.Fatal("invalid kg", value)
		}
	}
	cmd := valid
	cmd.ID = strings.ToUpper(cmd.ID)
	if cmd.validate() == nil {
		t.Fatal("noncanonical key accepted")
	}
	cmd = valid
	bad := "NaN"
	cmd.Precio = &bad
	if cmd.validate() == nil {
		t.Fatal("NaN price accepted")
	}
	tooPrecise := "1.23456"
	cmd = valid
	cmd.Precio = &tooPrecise
	if cmd.validate() == nil {
		t.Fatal("price would silently round in database")
	}
}

func TestSOAReceiptHTTPAuthorization(t *testing.T) {
	token := strings.Repeat("s", 32)
	mux := http.NewServeMux()
	registerSOAReceiptEndpoint(mux, &App{}, "inventario")
	up := httptest.NewServer(soaServiceHandler("inventario", token, mux))
	defer up.Close()
	target, _ := url.Parse(up.URL)
	bus := httptest.NewServer(soaBusSecurity(newSOABus(token, map[string]*url.URL{"inventario": target})))
	defer bus.Close()
	for _, tc := range []struct {
		caller, token string
		status        int
	}{{"", "", 401}, {"compras", "fake", 401}, {"pedidos", token, 403}, {"compras", token, 422}} {
		req, _ := http.NewRequest("POST", bus.URL+soaReceiptPath, strings.NewReader(`{}`))
		req.Header.Set("X-SOA-Caller", tc.caller)
		req.Header.Set("X-SOA-Token", tc.token)
		resp, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		resp.Body.Close()
		if resp.StatusCode != tc.status {
			t.Fatalf("caller=%s status=%d want=%d", tc.caller, resp.StatusCode, tc.status)
		}
	}
}

func temporarySOADatabase(t *testing.T, label string) *sql.DB {
	t.Helper()
	dsn := os.Getenv("ERP_TEST_DSN")
	if dsn == "" {
		t.Skip("ERP_TEST_DSN not configured")
	}
	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatal(err)
	}
	db.SetMaxOpenConns(1)
	schema := fmt.Sprintf("soa_%s_test_%d", label, time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		db.Close()
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if _, err := db.Exec("DROP SCHEMA " + schema + " CASCADE"); err != nil {
			t.Error(err)
		}
		db.Close()
	})
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	return db
}

func TestSOAReceiptLostAckDoesNotDuplicateStock(t *testing.T) {
	purchaseDB := temporarySOADatabase(t, "receipts_purchase")
	inventoryDB := temporarySOADatabase(t, "receipts_inventory")
	_, err := purchaseDB.Exec(`CREATE TABLE compras(codigo_compra TEXT PRIMARY KEY,codigo_proveedor TEXT,estado TEXT,moneda_codigo TEXT);
	CREATE TABLE compra_materias_detalle(id BIGINT PRIMARY KEY,codigo_compra TEXT,codigo_hilo TEXT,cantidad_kg NUMERIC(14,3),recibido_kg NUMERIC(14,3),precio_kg NUMERIC(14,4));
	CREATE TABLE abastecimientos(fecha DATE,codigo_proveedor TEXT,lote_origen TEXT,cantidad NUMERIC(14,3),unidad_codigo TEXT,codigo_compra TEXT,estado TEXT);
	INSERT INTO compras VALUES('COM-T','PV1','PENDIENTE','USD');
	INSERT INTO compra_materias_detalle VALUES(1,'COM-T','H1',5,0,100.50);`)
	if err != nil {
		t.Fatal(err)
	}
	_, err = inventoryDB.Exec(`CREATE TABLE ubicaciones_inventario(codigo_ubicacion TEXT PRIMARY KEY,nombre TEXT);
	CREATE TABLE lotes(codigo_lote TEXT PRIMARY KEY,tipo_lote TEXT,codigo_materia TEXT,fecha_produccion_recepcion TIMESTAMPTZ,cantidad_inicial NUMERIC(14,3),unidad_codigo TEXT,estado TEXT);
	CREATE TABLE inventario_saldos_iniciales(codigo_lote TEXT,codigo_ubicacion TEXT,cantidad_inicial NUMERIC(14,3),unidad_codigo TEXT);
	CREATE TABLE lote_proveedores(codigo_lote TEXT,codigo_proveedor TEXT);
	CREATE TABLE hilo_lote_detalle(codigo_lote TEXT,color TEXT,lote_proveedor TEXT,compra_item BIGINT,precio_kg NUMERIC(14,4),moneda TEXT);
	CREATE TABLE movimientos_inventario(fecha_hora TIMESTAMPTZ,tipo_movimiento TEXT,sentido TEXT,codigo_lote TEXT,codigo_ubicacion TEXT,cantidad NUMERIC(14,3),unidad_codigo TEXT,referencia TEXT);
	INSERT INTO ubicaciones_inventario VALUES('MP1','Almacén');`)
	if err != nil {
		t.Fatal(err)
	}
	inv := &App{db: &RebindDB{DB: inventoryDB}}
	purchase := &App{db: &RebindDB{DB: purchaseDB}}
	if err = inv.migrateSOAReceipts("inventario"); err != nil {
		t.Fatal(err)
	}
	if err = purchase.migrateSOAReceipts("compras"); err != nil {
		t.Fatal(err)
	}
	token := strings.Repeat("s", 32)
	mux := http.NewServeMux()
	registerSOAReceiptEndpoint(mux, inv, "inventario")
	var dropAck atomic.Bool
	dropAck.Store(true)
	up := httptest.NewServer(soaServiceHandler("inventario", token, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		recorded := httptest.NewRecorder()
		mux.ServeHTTP(recorded, r)
		if recorded.Code == 200 && dropAck.CompareAndSwap(true, false) {
			w.WriteHeader(503)
			return
		} // Inventory COMMITTED, response lost.
		for k, v := range recorded.Header() {
			w.Header()[k] = v
		}
		w.WriteHeader(recorded.Code)
		w.Write(recorded.Body.Bytes())
	})))
	defer up.Close()
	target, _ := url.Parse(up.URL)
	bus := httptest.NewServer(soaBusSecurity(newSOABus(token, map[string]*url.URL{"inventario": target})))
	defer bus.Close()
	purchase.soa, _ = newSOAServiceClient("compras", bus.URL, token)
	cmd := receiptTestCommand()
	if err = purchase.enqueueSOAReceipt(context.Background(), &cmd); err != nil {
		t.Fatal(err)
	}
	if err = purchase.deliverSOAReceipt(context.Background(), cmd.ID); err != nil {
		t.Fatal(err)
	}
	var state string
	var received string
	purchaseDB.QueryRow(`SELECT estado FROM soa_compra_recepciones WHERE command_id=$1`, cmd.ID).Scan(&state)
	purchaseDB.QueryRow(`SELECT recibido_kg::text FROM compra_materias_detalle WHERE id=1`).Scan(&received)
	if state != "PENDIENTE" || received != "0.000" {
		t.Fatalf("lost ack state=%s received=%s", state, received)
	}
	// Pending quantities count against the purchase line's remaining capacity.
	excess := receiptTestCommand()
	excess.ID = strings.Repeat("cd", 16)
	excess.KG = "3.000"
	if err = purchase.enqueueSOAReceipt(context.Background(), &excess); err == nil {
		t.Fatal("over-receipt accepted while first command is pending")
	}
	if _, err = purchaseDB.Exec(`UPDATE soa_compra_recepciones SET proximo_intento=now()`); err != nil {
		t.Fatal(err)
	}
	if err = purchase.deliverSOAReceipt(context.Background(), cmd.ID); err != nil {
		t.Fatal(err)
	}
	if err = purchase.deliverSOAReceipt(context.Background(), cmd.ID); err != nil {
		t.Fatal(err)
	}
	if err = purchase.enqueueSOAReceipt(context.Background(), &cmd); err != nil {
		t.Fatal("duplicate enqueue failed", err)
	}
	var lots, moves, inbox, abast int
	inventoryDB.QueryRow(`SELECT COUNT(*) FROM lotes`).Scan(&lots)
	inventoryDB.QueryRow(`SELECT COUNT(*) FROM movimientos_inventario`).Scan(&moves)
	inventoryDB.QueryRow(`SELECT COUNT(*) FROM soa_inventario_recepciones`).Scan(&inbox)
	purchaseDB.QueryRow(`SELECT COUNT(*) FROM abastecimientos`).Scan(&abast)
	purchaseDB.QueryRow(`SELECT estado FROM soa_compra_recepciones WHERE command_id=$1`, cmd.ID).Scan(&state)
	purchaseDB.QueryRow(`SELECT recibido_kg::text FROM compra_materias_detalle WHERE id=1`).Scan(&received)
	if lots != 1 || moves != 1 || inbox != 1 || abast != 1 || state != "APLICADA" || received != "2.500" {
		t.Fatalf("lots=%d moves=%d inbox=%d abastecimientos=%d state=%s received=%s", lots, moves, inbox, abast, state, received)
	}
	changed := cmd
	changed.Color = "Otro color"
	if _, status, err := inv.applySOAInventoryReceipt(context.Background(), changed); err == nil || status != 409 {
		t.Fatal("different payload with same key accepted")
	}
	invalid := cmd
	invalid.ID = strings.Repeat("ef", 16)
	invalid.Ubicacion = "INVALIDA"
	if _, status, err := inv.applySOAInventoryReceipt(context.Background(), invalid); err == nil || status != 422 {
		t.Fatal("unknown location accepted")
	}
	inventoryDB.QueryRow(`SELECT COUNT(*) FROM soa_inventario_recepciones`).Scan(&inbox)
	if inbox != 1 {
		t.Fatal("failed command left inbox state")
	}
}
