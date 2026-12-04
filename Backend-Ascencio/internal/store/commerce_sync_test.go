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

func TestStatusOwnership(t *testing.T) {
	for _, tc := range []struct{ erp, web, want string }{
		{"CONFIRMADO", "pendiente_pago", "pendiente_pago"},
		{"DESPACHADO", "pendiente_pago", "pendiente_pago"},
		{"PREPARACION", "pagado", "preparando"},
		{"DESPACHADO", "preparando", "enviado"},
		{"CANCELADO", "pagado", "cancelado"},
		{"CONFIRMADO", "cancelado", "cancelado"},
		{"CANCELADO", "entregado", "entregado"},
	} {
		if got := erpToWebStatus(tc.erp, tc.web); got != tc.want {
			t.Errorf("%s/%s = %s, want %s", tc.erp, tc.web, got, tc.want)
		}
	}
}

// The integration test uses disposable schemas, never deletes business records.
func TestCommerceBridgeIntegration(t *testing.T) {
	shopDSN, erpDSN := os.Getenv("SHOP_COMMERCE_TEST_DSN"), os.Getenv("ERP_COMMERCE_TEST_DSN")
	if shopDSN == "" || erpDSN == "" {
		t.Skip("Set both commerce test DSNs for isolated database verification")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 90*time.Second)
	defer cancel()
	schema := fmt.Sprintf("test_commerce_%d", time.Now().UnixNano())
	poolFor := func(dsn string, tables []string) *pgxpool.Pool {
		admin, err := pgxpool.New(ctx, dsn)
		if err != nil {
			t.Fatal(err)
		}
		quote := pgx.Identifier{schema}.Sanitize()
		if _, err = admin.Exec(ctx, "CREATE SCHEMA "+quote); err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() {
			clean, cancel := context.WithTimeout(context.Background(), 10*time.Second)
			defer cancel()
			admin.Exec(clean, "DROP SCHEMA "+quote+" CASCADE")
			admin.Close()
		})
		for _, table := range tables {
			if _, err = admin.Exec(ctx, "CREATE TABLE "+quote+"."+table+" (LIKE public."+table+" INCLUDING ALL)"); err != nil {
				t.Fatal(err)
			}
		}
		cfg, err := pgxpool.ParseConfig(dsn)
		if err != nil {
			t.Fatal(err)
		}
		cfg.AfterConnect = func(ctx context.Context, c *pgx.Conn) error {
			_, err := c.Exec(ctx, "SET search_path TO "+quote)
			return err
		}
		pool, err := pgxpool.NewWithConfig(ctx, cfg)
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(pool.Close)
		return pool
	}
	shop := poolFor(shopDSN, []string{"customers", "products", "orders", "order_items", "order_status_history"})
	crm := poolFor(erpDSN, []string{"clientes", "cliente_contactos", "cliente_direcciones", "paises", "unidades_medida", "monedas", "productos", "producto_publicaciones", "pedidos", "pedido_detalle", "aplicaciones_pago", "comprobantes_pago"})
	s := New(shop)
	s.CRM = crm
	if err := s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if err := s.MigrateCommerceCRM(ctx); err != nil {
		t.Fatal(err)
	}
	// Copy a catalog row with non-sensitive product fields, then give it a test identity.
	_, err := shop.Exec(ctx, `INSERT INTO products SELECT * FROM public.products WHERE id=(SELECT min(id) FROM public.products)`)
	if err != nil {
		t.Fatal(err)
	}
	// Publication stores an unspecified fiber as NULL; this must not prevent checkout.
	_, err = shop.Exec(ctx, `UPDATE products SET slug='prenda-prueba',name='Prenda de prueba',stock=2,price=100,active=true,visibility='public',countries='PE',fiber=NULL`)
	if err != nil {
		t.Fatal(err)
	}
	if err = s.syncCatalog(ctx); err != nil {
		t.Fatal(err)
	}
	// Mimic ERP publication: the available units configured there are the
	// starting stock mirrored by the ecommerce catalog.
	if _, err = crm.Exec(ctx, `INSERT INTO stock_productos(codigo_producto,unidades_disponibles)
		SELECT codigo_producto,stock_disponible FROM web_catalogo_snapshot
		ON CONFLICT(codigo_producto) DO UPDATE SET unidades_disponibles=EXCLUDED.unidades_disponibles`); err != nil {
		t.Fatal(err)
	}
	buyer := Buyer{CheckoutKey: "commerce-test-checkout", BuyerName: "Cliente de prueba", BuyerEmail: "commerce@example.invalid", BuyerPhone: "999000000", DocumentNumber: "00000000", Region: "Prueba", City: "Prueba", Address: "Dirección de prueba", ShippingAgency: "Shalom", PaymentMethod: "transferencia"}
	buyer.DeliveryMethod = "delivery"
	order, err := s.CreateCheckoutOrder(ctx, map[string]int{"prenda-prueba": 1}, "PE", buyer, "127.0.0.1", "test", true, "es")
	if err != nil {
		t.Fatal(err)
	}
	var subtotal, shipping, amount float64
	var delivery string
	if err = shop.QueryRow(ctx, `SELECT subtotal,shipping_cost,amount,shipping_agency FROM orders WHERE id=$1`, order.ID).Scan(&subtotal, &shipping, &amount, &delivery); err != nil {
		t.Fatal(err)
	}
	if subtotal != 100 || shipping != 20 || amount != 120 || order.Amount != 120 || delivery != "Envío a domicilio" {
		t.Fatalf("Incorrect persisted shipping/total: %v, %v, %v, %v, %s", subtotal, shipping, amount, order.Amount, delivery)
	}
	retry, err := s.CreateCheckoutOrder(ctx, map[string]int{"prenda-prueba": 1}, "PE", buyer, "", "test", true, "es")
	if err != nil || retry.ID != order.ID {
		t.Fatal("Checkout retry duplicated the order")
	}
	if err = s.FlushCRMSync(ctx); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 2; i++ {
		if err = s.SyncCommerce(ctx); err != nil {
			t.Fatal(err)
		}
	}
	var count, stock int
	var state string
	crm.QueryRow(ctx, `SELECT count(*) FROM pedidos`).Scan(&count)
	if count != 1 {
		t.Fatalf("Duplicate/missing order: %d", count)
	}
	crm.QueryRow(ctx, `SELECT count(*) FROM pedido_detalle`).Scan(&count)
	if count != 1 {
		t.Fatalf("Duplicate/missing lines: %d", count)
	}
	shop.QueryRow(ctx, `SELECT stock FROM products`).Scan(&stock)
	if stock != 1 {
		t.Fatalf("Reservation failed: %d", stock)
	}
	var available, reserved float64
	if err = crm.QueryRow(ctx, `SELECT unidades_disponibles,unidades_reservadas FROM stock_productos`).Scan(&available, &reserved); err != nil {
		t.Fatal(err)
	}
	if available != 1 || reserved != 1 {
		t.Fatalf("ERP stock not reserved on web checkout import: available %.0f reserved %.0f", available, reserved)
	}
	// Regression: an ERP order that still holds its lines but lost the web_pedidos mirror
	// must re-sync instead of failing forever on pedido_detalle_pkey.
	if _, err = crm.Exec(ctx, `DELETE FROM web_pedidos WHERE web_order_id=$1`, order.ID); err != nil {
		t.Fatal(err)
	}
	if _, err = shop.Exec(ctx, `INSERT INTO crm_order_outbox(order_id) VALUES($1) ON CONFLICT DO NOTHING`, order.ID); err != nil {
		t.Fatal(err)
	}
	if err = s.SyncCommerce(ctx); err != nil {
		t.Fatalf("retry with a pre-existing order line must be idempotent: %v", err)
	}
	crm.QueryRow(ctx, `SELECT count(*) FROM pedido_detalle`).Scan(&count)
	if count != 1 {
		t.Fatalf("Retry duplicated lines: %d", count)
	}
	var outbox int
	shop.QueryRow(ctx, `SELECT count(*) FROM crm_order_outbox WHERE order_id=$1`, order.ID).Scan(&outbox)
	if outbox != 0 {
		t.Fatalf("Converged order stayed in the outbox: %d", outbox)
	}
	_, err = crm.Exec(ctx, `UPDATE pedidos SET estado='CONFIRMADO'`)
	if err != nil {
		t.Fatal(err)
	}
	if err = s.SyncCommerce(ctx); err != nil {
		t.Fatal(err)
	}
	shop.QueryRow(ctx, `SELECT status FROM orders WHERE id=$1`, order.ID).Scan(&state)
	if state != "pendiente_pago" {
		t.Fatal("Operational confirmation falsely marked payment")
	}
	buyer.CheckoutKey = "different-checkout"
	if _, err = s.CreateCheckoutOrder(ctx, map[string]int{"prenda-prueba": 2}, "PE", buyer, "", "test", true, "es"); err == nil {
		t.Fatal("Overselling allowed")
	}
	_, err = crm.Exec(ctx, `UPDATE pedidos SET estado='CANCELADO'`)
	if err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 3; i++ {
		if err = s.SyncCommerce(ctx); err != nil {
			t.Fatal(err)
		}
	}
	shop.QueryRow(ctx, `SELECT status FROM orders WHERE id=$1`, order.ID).Scan(&state)
	if state != "cancelado" {
		t.Fatal("Cancellation missing from web")
	}
	shop.QueryRow(ctx, `SELECT stock FROM products`).Scan(&stock)
	if stock != 2 {
		t.Fatalf("Cancellation released incorrect stock: %d", stock)
	}
	if err = crm.QueryRow(ctx, `SELECT unidades_disponibles,unidades_reservadas FROM stock_productos`).Scan(&available, &reserved); err != nil {
		t.Fatal(err)
	}
	if available != 2 || reserved != 0 {
		t.Fatalf("ERP stock not released on cancellation: available %.0f reserved %.0f", available, reserved)
	}
	crm.QueryRow(ctx, `SELECT count(*) FROM clientes`).Scan(&count)
	if count != 1 {
		t.Fatalf("Duplicate client: %d", count)
	}
	buyer.CheckoutKey = "paid-checkout"
	buyer.DeliveryMethod = "pickup"
	paidOrder, err := s.CreateCheckoutOrder(ctx, map[string]int{"prenda-prueba": 1}, "PE", buyer, "", "test", true, "es")
	if err != nil {
		t.Fatal(err)
	}
	if err = s.SyncCommerce(ctx); err != nil {
		t.Fatal(err)
	}
	_, err = crm.Exec(ctx, `INSERT INTO comprobantes_pago(codigo_pago,tipo_documento,codigo_cliente,rol_contraparte,estado,moneda_codigo,monto_total) SELECT 'TEST-PAGO','FACTURA',codigo_cliente,'EMISOR','EMITIDO','PEN',100 FROM pedidos WHERE codigo_pedido=$1`, paidOrder.OrderCode)
	if err != nil {
		t.Fatal(err)
	}
	_, err = crm.Exec(ctx, `INSERT INTO aplicaciones_pago(id_aplicacion,codigo_pago,codigo_pedido,fecha,monto_aplicado) VALUES(1,'TEST-PAGO',$1,current_date,50)`, paidOrder.OrderCode)
	if err != nil {
		t.Fatal(err)
	}
	assertPaidState := func(want string) {
		t.Helper()
		if err = s.SyncCommerce(ctx); err != nil {
			t.Fatal(err)
		}
		if err = shop.QueryRow(ctx, `SELECT status FROM orders WHERE id=$1`, paidOrder.ID).Scan(&state); err != nil {
			t.Fatal(err)
		}
		if state != want {
			t.Fatalf("payment/fulfilment status: got %s want %s", state, want)
		}
	}
	assertPaidState("pendiente_pago")
	if _, err = crm.Exec(ctx, `UPDATE comprobantes_pago SET estado='PAGADO' WHERE codigo_pago='TEST-PAGO'`); err != nil {
		t.Fatal(err)
	}
	assertPaidState("pendiente_pago")
	if _, err = crm.Exec(ctx, `UPDATE aplicaciones_pago SET monto_aplicado=100 WHERE id_aplicacion=1`); err != nil {
		t.Fatal(err)
	}
	assertPaidState("pagado")
	if _, err = crm.Exec(ctx, `UPDATE web_pedidos SET seguimiento_solicitado='DEMO-TRACKING' WHERE codigo_pedido=$1`, paidOrder.OrderCode); err != nil {
		t.Fatal(err)
	}
	assertPaidState("pagado")
	var tracking string
	if err = shop.QueryRow(ctx, `SELECT shipping_tracking FROM orders WHERE id=$1`, paidOrder.ID).Scan(&tracking); err != nil {
		t.Fatal(err)
	}
	if tracking != "DEMO-TRACKING" {
		t.Fatal("ERP tracking did not reach the customer order")
	}
	for _, step := range []struct{ erp, web string }{{"PREPARACION", "preparando"}, {"DESPACHADO", "enviado"}, {"ENTREGADO", "entregado"}} {
		if _, err = crm.Exec(ctx, `UPDATE pedidos SET estado=$1 WHERE codigo_pedido=$2`, step.erp, paidOrder.OrderCode); err != nil {
			t.Fatal(err)
		}
		assertPaidState(step.web)
	}
}
