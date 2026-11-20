package store

import (
	"context"
	"fmt"
	"os"
	"testing"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

func TestCommercialStockReconciliation(t *testing.T) {
	dsn := os.Getenv("SHOP_COMMERCE_TEST_DSN")
	if dsn == "" {
		t.Skip("Set SHOP_COMMERCE_TEST_DSN for isolated PostgreSQL verification")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	admin, err := pgxpool.New(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(admin.Close)
	pool := func(label, ddl string) *pgxpool.Pool {
		schema := pgx.Identifier{fmt.Sprintf("test_stock_%s_%d", label, time.Now().UnixNano())}.Sanitize()
		if _, e := admin.Exec(ctx, "CREATE SCHEMA "+schema); e != nil {
			t.Fatal(e)
		}
		t.Cleanup(func() { _, _ = admin.Exec(context.Background(), "DROP SCHEMA "+schema+" CASCADE") })
		cfg, e := pgxpool.ParseConfig(dsn)
		if e != nil {
			t.Fatal(e)
		}
		cfg.AfterConnect = func(ctx context.Context, c *pgx.Conn) error {
			_, e := c.Exec(ctx, "SET search_path TO "+schema)
			return e
		}
		p, e := pgxpool.NewWithConfig(ctx, cfg)
		if e != nil {
			t.Fatal(e)
		}
		t.Cleanup(p.Close)
		if _, e = p.Exec(ctx, ddl); e != nil {
			t.Fatal(e)
		}
		return p
	}
	shop := pool("shop", `CREATE TABLE products(id BIGINT PRIMARY KEY,slug TEXT,stock INT CHECK(stock>=0));
	 CREATE TABLE crm_order_outbox(order_id BIGINT PRIMARY KEY);
	 INSERT INTO products VALUES(1,'ruana',3);`)
	crm := pool("erp", `CREATE TABLE stock_productos(codigo_producto TEXT PRIMARY KEY,unidades_disponibles NUMERIC,unidades_reservadas NUMERIC);
	 CREATE TABLE web_catalogo_snapshot(codigo_producto TEXT,web_product_id BIGINT,stock_disponible INT,sincronizado_el TIMESTAMPTZ);
	 INSERT INTO stock_productos VALUES('RUA',0,10);
	 INSERT INTO web_catalogo_snapshot VALUES('RUA',1,3,now());`)
	s := New(shop)
	s.CRM = crm
	check := func(want int) {
		t.Helper()
		var got int
		if e := shop.QueryRow(ctx, `SELECT stock FROM products WHERE id=1`).Scan(&got); e != nil {
			t.Fatal(e)
		}
		if got != want {
			t.Fatalf("stock=%d want=%d", got, want)
		}
	}
	if err = s.reconcileCommercialStock(ctx); err != nil {
		t.Fatal(err)
	}
	check(0)
	var reserved int
	if err = crm.QueryRow(ctx, `SELECT unidades_reservadas FROM stock_productos WHERE codigo_producto='RUA'`).Scan(&reserved); err != nil {
		t.Fatal(err)
	}
	if reserved != 10 {
		t.Fatal("Reconciliation changed reservations")
	}
	if _, err = crm.Exec(ctx, `UPDATE stock_productos SET unidades_disponibles=5`); err != nil {
		t.Fatal(err)
	}
	if err = s.reconcileCommercialStock(ctx); err != nil {
		t.Fatal(err)
	}
	check(5)
	// A concurrent checkout already deducted two units, but its ERP import is pending.
	if _, err = shop.Exec(ctx, `UPDATE products SET stock=3;INSERT INTO crm_order_outbox VALUES(1)`); err != nil {
		t.Fatal(err)
	}
	if err = s.reconcileCommercialStock(ctx); err != nil {
		t.Fatal(err)
	}
	check(3)
	// A failing import must still hide stale stock if the ERP is exhausted.
	if _, err = crm.Exec(ctx, `UPDATE stock_productos SET unidades_disponibles=0`); err != nil {
		t.Fatal(err)
	}
	if err = s.reconcileCommercialStock(ctx); err != nil {
		t.Fatal(err)
	}
	check(0)
	if _, err = crm.Exec(ctx, `UPDATE stock_productos SET unidades_disponibles=3`); err != nil {
		t.Fatal(err)
	}
	if _, err = shop.Exec(ctx, `DELETE FROM crm_order_outbox`); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 2; i++ {
		if err = s.reconcileCommercialStock(ctx); err != nil {
			t.Fatal(err)
		}
	}
	check(3)
	var snapshot int
	if err = crm.QueryRow(ctx, `SELECT stock_disponible FROM web_catalogo_snapshot WHERE web_product_id=1`).Scan(&snapshot); err != nil {
		t.Fatal(err)
	}
	if snapshot != 3 {
		t.Fatalf("snapshot=%d want=3", snapshot)
	}
}
