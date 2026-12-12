package main

import (
	"database/sql"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"
)

func TestCancelWebOrderReleasesCommercialStock(t *testing.T) {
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
	schema := fmt.Sprintf("erp_cancel_stock_test_%d", time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DROP SCHEMA " + schema + " CASCADE")
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec(`
		CREATE TABLE productos(codigo_producto TEXT PRIMARY KEY);
		CREATE TABLE pedidos(codigo_pedido TEXT PRIMARY KEY, estado TEXT NOT NULL);
		CREATE TABLE web_pedidos(
			codigo_pedido TEXT PRIMARY KEY REFERENCES pedidos,
			estado_web TEXT NOT NULL, seguimiento_solicitado TEXT
		);
		CREATE TABLE pedido_detalle(
			codigo_pedido TEXT REFERENCES pedidos, item INTEGER,
			codigo_producto TEXT REFERENCES productos, cantidad NUMERIC,
			PRIMARY KEY(codigo_pedido,item)
		);
	` + productStockDDL + `
		INSERT INTO productos VALUES('PON-001'),('RUA-001');
		INSERT INTO pedidos VALUES('ASC-PRUEBA','COTIZADO');
		INSERT INTO web_pedidos VALUES('ASC-PRUEBA','pendiente_pago',NULL);
		INSERT INTO pedido_detalle VALUES('ASC-PRUEBA',1,'PON-001',1),('ASC-PRUEBA',2,'RUA-001',2);
		INSERT INTO stock_productos(codigo_producto,unidades_disponibles,unidades_reservadas)
			VALUES('PON-001',9,3),('RUA-001',8,2);
		INSERT INTO stock_producto_movimientos(codigo_pedido,item,codigo_producto,tipo,cantidad)
			VALUES('ASC-PRUEBA',1,'PON-001','RESERVA',1),('ASC-PRUEBA',2,'RUA-001','RESERVA',2);
	`)
	if err != nil {
		t.Fatal(err)
	}

	app := &App{db: &RebindDB{db}}
	for attempt := 0; attempt < 2; attempt++ {
		request := httptest.NewRequest(http.MethodPost, "/pedidos/ASC-PRUEBA/estado-web", strings.NewReader("estado=CANCELADO"))
		request.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		request.SetPathValue("id", "ASC-PRUEBA")
		app.hWebPedidoEstado(httptest.NewRecorder(), request)

		var state string
		if err = db.QueryRow("SELECT estado FROM pedidos WHERE codigo_pedido='ASC-PRUEBA'").Scan(&state); err != nil {
			t.Fatal(err)
		}
		if state != "CANCELADO" {
			t.Fatalf("estado del pedido = %s, se esperaba CANCELADO", state)
		}
		for product, wantReserved := range map[string]float64{"PON-001": 2, "RUA-001": 0} {
			var available, reserved float64
			err = db.QueryRow("SELECT unidades_disponibles,unidades_reservadas FROM stock_productos WHERE codigo_producto=$1", product).Scan(&available, &reserved)
			if err != nil {
				t.Fatal(err)
			}
			if available != 10 || reserved != wantReserved {
				t.Fatalf("%s: disponibles=%g, reservadas=%g, se esperaba 10 y %g", product, available, reserved, wantReserved)
			}
		}
	}
	var releases int
	if err = db.QueryRow("SELECT count(*) FROM stock_producto_movimientos WHERE codigo_pedido='ASC-PRUEBA' AND tipo='LIBERACION'").Scan(&releases); err != nil {
		t.Fatal(err)
	}
	if releases != 2 {
		t.Fatalf("movimientos de liberación = %d, se esperaba uno por cada línea", releases)
	}
}
