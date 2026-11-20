package store

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
)

// Each database owns its records. Durable queues bridge them without distributed transactions.
const commerceQueueDDL = `
ALTER TABLE orders ADD COLUMN IF NOT EXISTS checkout_key TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS orders_checkout_key_unique ON orders(checkout_key) WHERE checkout_key IS NOT NULL;
CREATE TABLE IF NOT EXISTS crm_order_outbox(order_id BIGINT PRIMARY KEY REFERENCES orders(id) ON DELETE CASCADE,version BIGINT NOT NULL DEFAULT 1,attempts INT NOT NULL DEFAULT 0,updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),last_error TEXT NOT NULL DEFAULT '',next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT now());
ALTER TABLE crm_order_outbox ADD COLUMN IF NOT EXISTS last_error TEXT NOT NULL DEFAULT '';
ALTER TABLE crm_order_outbox ADD COLUMN IF NOT EXISTS next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT now();
CREATE OR REPLACE FUNCTION queue_crm_order() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE oid BIGINT; BEGIN
 IF TG_TABLE_NAME='orders' THEN oid=NEW.id; ELSE oid=NEW.order_id; END IF;
 INSERT INTO crm_order_outbox(order_id) VALUES(oid) ON CONFLICT(order_id) DO UPDATE SET version=crm_order_outbox.version+1,attempts=0,last_error='',next_attempt_at=now(),updated_at=now(); RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS orders_crm_queue ON orders;
CREATE TRIGGER orders_crm_queue AFTER INSERT OR UPDATE ON orders FOR EACH ROW EXECUTE FUNCTION queue_crm_order();
DROP TRIGGER IF EXISTS items_crm_queue ON order_items;
CREATE TRIGGER items_crm_queue AFTER INSERT OR UPDATE ON order_items FOR EACH ROW EXECUTE FUNCTION queue_crm_order();
INSERT INTO crm_order_outbox(order_id) SELECT id FROM orders ON CONFLICT DO NOTHING;
INSERT INTO crm_customer_outbox(customer_id) SELECT id FROM customers ON CONFLICT DO NOTHING;
CREATE OR REPLACE FUNCTION queue_crm_address() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE owner_id BIGINT; BEGIN
 IF TG_OP='DELETE' THEN owner_id=OLD.customer_id; ELSE owner_id=NEW.customer_id; END IF;
 INSERT INTO crm_customer_outbox(customer_id) SELECT id FROM customers WHERE id=owner_id
 ON CONFLICT(customer_id) DO UPDATE SET version=crm_customer_outbox.version+1,attempts=0,updated_at=now();
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS addresses_crm_queue ON customer_addresses;
CREATE TRIGGER addresses_crm_queue AFTER INSERT OR UPDATE OR DELETE ON customer_addresses FOR EACH ROW EXECUTE FUNCTION queue_crm_address();
`

const commerceCRMDDL = `
ALTER TABLE cliente_direcciones ADD COLUMN IF NOT EXISTS web_origen TEXT;
ALTER TABLE cliente_direcciones ADD COLUMN IF NOT EXISTS web_etiqueta TEXT;
ALTER TABLE cliente_direcciones ADD COLUMN IF NOT EXISTS web_linea1 TEXT;
ALTER TABLE cliente_direcciones ADD COLUMN IF NOT EXISTS web_ubicacion TEXT;
ALTER TABLE cliente_direcciones ADD COLUMN IF NOT EXISTS web_referencia TEXT;
ALTER TABLE cliente_direcciones ADD COLUMN IF NOT EXISTS web_predeterminada BOOLEAN;
CREATE UNIQUE INDEX IF NOT EXISTS cliente_direcciones_web_origen ON cliente_direcciones(codigo_cliente,web_origen) WHERE web_origen IS NOT NULL;
CREATE TABLE IF NOT EXISTS web_catalogo_snapshot(
 codigo_producto TEXT PRIMARY KEY REFERENCES productos(codigo_producto),web_product_id BIGINT UNIQUE NOT NULL,slug TEXT UNIQUE NOT NULL,
 nombre TEXT NOT NULL,categoria TEXT NOT NULL,imagen TEXT NOT NULL,fibra TEXT NOT NULL,precio NUMERIC(12,2) NOT NULL,stock_disponible INT NOT NULL,
 activo BOOLEAN NOT NULL,sincronizado_el TIMESTAMPTZ NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS web_pedidos(
 codigo_pedido TEXT PRIMARY KEY REFERENCES pedidos(codigo_pedido),web_order_id BIGINT UNIQUE NOT NULL,
 estado_web TEXT NOT NULL,ultimo_estado_erp TEXT NOT NULL,comprador TEXT NOT NULL,correo TEXT NOT NULL,telefono TEXT NOT NULL,
 documento TEXT NOT NULL,pais TEXT NOT NULL,region TEXT NOT NULL,ciudad TEXT NOT NULL,direccion TEXT NOT NULL,
 agencia TEXT NOT NULL,metodo_pago TEXT NOT NULL,notas TEXT NOT NULL DEFAULT '',subtotal NUMERIC(12,2) NOT NULL,
 envio NUMERIC(12,2) NOT NULL,total NUMERIC(12,2) NOT NULL,seguimiento TEXT NOT NULL DEFAULT '',sincronizado_el TIMESTAMPTZ NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS web_integracion_estado(id INT PRIMARY KEY CHECK(id=1),ultimo_exito TIMESTAMPTZ NOT NULL);
ALTER TABLE web_pedidos ADD COLUMN IF NOT EXISTS seguimiento_solicitado TEXT;
CREATE TABLE IF NOT EXISTS stock_productos(
 codigo_producto TEXT PRIMARY KEY REFERENCES productos(codigo_producto),
 unidades_disponibles NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK(unidades_disponibles>=0),
 unidades_reservadas NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK(unidades_reservadas>=0),
 actualizado_el TIMESTAMPTZ NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS stock_producto_movimientos(
 id BIGSERIAL PRIMARY KEY,codigo_pedido TEXT NOT NULL,item INT NOT NULL,
 codigo_producto TEXT NOT NULL REFERENCES productos(codigo_producto),
 tipo TEXT NOT NULL CHECK(tipo IN('RESERVA','LIBERACION','DESPACHO')),
 cantidad NUMERIC(12,2) NOT NULL CHECK(cantidad>0),creado_el TIMESTAMPTZ NOT NULL DEFAULT now(),
 UNIQUE(codigo_pedido,item,tipo));
`

func (s *Store) MigrateCommerceCRM(ctx context.Context) error {
	if s.CRM == nil {
		return nil
	}
	if _, err := s.Pool.Exec(ctx, commerceQueueDDL); err != nil {
		return err
	}
	_, err := s.CRM.Exec(ctx, commerceCRMDDL)
	return err
}

func webToERPStatus(status string) string {
	switch status {
	case "pagado":
		return "CONFIRMADO"
	case "preparando":
		return "PREPARACION"
	case "enviado":
		return "DESPACHADO"
	case "entregado":
		return "ENTREGADO"
	case "cancelado":
		return "CANCELADO"
	default:
		return "COTIZADO"
	}
}

// Confirmation is an operational decision, never proof of payment.
func erpToWebStatus(status, current string) string {
	if current == "cancelado" || current == "entregado" {
		return current
	}
	switch status {
	case "CANCELADO":
		return "cancelado"
	case "EN_PRODUCCION", "PREPARACION":
		if current != "pendiente_pago" {
			return "preparando"
		}
	case "DESPACHADO":
		if current != "pendiente_pago" {
			return "enviado"
		}
	case "ENTREGADO", "CERRADO":
		if current != "pendiente_pago" {
			return "entregado"
		}
	}
	return current
}

func (s *Store) SyncCommerce(ctx context.Context) error {
	if s.CRM == nil {
		return nil
	}
	// Serialize replicas using a session lock held on a dedicated connection.
	conn, err := s.Pool.Acquire(ctx)
	if err != nil {
		return err
	}
	defer conn.Release()
	var locked bool
	if err = conn.QueryRow(ctx, `SELECT pg_try_advisory_lock(741932870)`).Scan(&locked); err != nil {
		return err
	}
	if !locked {
		return nil
	}
	defer func() {
		cleanup, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		defer cancel()
		conn.Exec(cleanup, `SELECT pg_advisory_unlock(741932870)`)
	}()
	if err = s.syncCatalog(ctx); err != nil {
		return fmt.Errorf("catalog: %w", err)
	}
	if err = s.flushOrders(ctx); err != nil {
		// Failed imports must not leave stale sellable units on the storefront.
		// Reconciliation may lower stock with pending work, but never raise it.
		if reconcileErr := s.reconcileCommercialStock(ctx); reconcileErr != nil {
			return fmt.Errorf("orders: %w; stock reconciliation: %v", err, reconcileErr)
		}
		return fmt.Errorf("orders: %w", err)
	}
	if err = s.syncERPOrderProgress(ctx); err != nil {
		return fmt.Errorf("progress: %w", err)
	}
	if err = s.reconcileCommercialStock(ctx); err != nil {
		return fmt.Errorf("commercial stock: %w", err)
	}
	_, err = s.CRM.Exec(ctx, `INSERT INTO web_integracion_estado(id,ultimo_exito) VALUES(1,now()) ON CONFLICT(id) DO UPDATE SET ultimo_exito=now()`)
	return err
}

func (s *Store) syncCatalog(ctx context.Context) error {
	rows, err := s.Pool.Query(ctx, `SELECT id,slug,name,COALESCE(category,''),COALESCE(image,''),COALESCE(fiber,''),price,stock,active FROM products ORDER BY id`)
	if err != nil {
		return err
	}
	type product struct {
		id                                 int64
		slug, name, category, image, fiber string
		price                              float64
		stock                              int
		active                             bool
	}
	var products []product
	for rows.Next() {
		var p product
		if err = rows.Scan(&p.id, &p.slug, &p.name, &p.category, &p.image, &p.fiber, &p.price, &p.stock, &p.active); err != nil {
			rows.Close()
			return err
		}
		products = append(products, p)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	tx, err := s.CRM.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	if _, err = tx.Exec(ctx, `INSERT INTO unidades_medida(codigo,nombre) VALUES('UNIDAD','Unidad') ON CONFLICT DO NOTHING; INSERT INTO monedas(codigo,nombre) VALUES('PEN','Sol peruano') ON CONFLICT DO NOTHING`); err != nil {
		return err
	}
	for _, p := range products {
		code := fmt.Sprintf("WEB-P-%d", p.id)
		var existing string
		err = tx.QueryRow(ctx, `SELECT codigo_producto FROM producto_publicaciones WHERE slug_tienda=$1`, p.slug).Scan(&existing)
		if err == nil {
			code = existing
		} else if !errors.Is(err, pgx.ErrNoRows) {
			return err
		}
		state := "DESCONTINUADO"
		if p.active {
			state = "ACTIVO"
		}
		// Never overwrite an ERP-authored technical sheet with commercial data.
		if _, err = tx.Exec(ctx, `INSERT INTO productos(codigo_producto,nombre_comercial,estado,unidad_inventario,fecha_alta) VALUES($1,$2,$3,'UNIDAD',current_date) ON CONFLICT(codigo_producto) DO NOTHING`, code, p.name, state); err != nil {
			return err
		}
		if _, err = tx.Exec(ctx, `INSERT INTO producto_publicaciones(codigo_producto,slug_tienda,precio,estado,mensaje) VALUES($1,$2,$3,'publicado','Vinculado automáticamente con la tienda') ON CONFLICT(codigo_producto) DO NOTHING`, code, p.slug, p.price); err != nil {
			return err
		}
		if _, err = tx.Exec(ctx, `INSERT INTO web_catalogo_snapshot(codigo_producto,web_product_id,slug,nombre,categoria,imagen,fibra,precio,stock_disponible,activo) VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) ON CONFLICT(codigo_producto) DO UPDATE SET slug=EXCLUDED.slug,nombre=EXCLUDED.nombre,categoria=EXCLUDED.categoria,imagen=EXCLUDED.imagen,fibra=EXCLUDED.fibra,precio=EXCLUDED.precio,stock_disponible=EXCLUDED.stock_disponible,activo=EXCLUDED.activo,sincronizado_el=now()`, code, p.id, p.slug, p.name, p.category, p.image, p.fiber, p.price, p.stock, p.active); err != nil {
			return err
		}
	}
	return tx.Commit(ctx)
}

type webOrder struct {
	id                                                                                                           int64
	code, status, name, email, phone, document, country, region, city, address, agency, payment, notes, tracking string
	subtotal, shipping, total                                                                                    float64
	created                                                                                                      time.Time
}

func (s *Store) flushOrders(ctx context.Context) error {
	rows, err := s.Pool.Query(ctx, `SELECT order_id,version FROM crm_order_outbox WHERE next_attempt_at<=now() ORDER BY next_attempt_at LIMIT 50`)
	if err != nil {
		return err
	}
	type item struct{ id, version int64 }
	var items []item
	for rows.Next() {
		var i item
		if err = rows.Scan(&i.id, &i.version); err != nil {
			rows.Close()
			return err
		}
		items = append(items, i)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	var firstErr error
	for _, i := range items {
		if err = s.syncOrder(ctx, i.id); err != nil {
			// Backoff exponencial: un pedido con datos inconsistentes no debe martillar la
			// base cada 5 s ni bloquear al resto de la cola.
			s.Pool.Exec(ctx, `UPDATE crm_order_outbox
				SET attempts=attempts+1,
				    last_error=$2,
				    updated_at=now(),
				    next_attempt_at=now() + make_interval(secs => LEAST(300, 5 * power(2, LEAST(attempts, 6))))
				WHERE order_id=$1`, i.id, err.Error())
			if firstErr == nil {
				firstErr = err
			}
			continue
		}
		if _, err = s.Pool.Exec(ctx, `DELETE FROM crm_order_outbox WHERE order_id=$1 AND version=$2`, i.id, i.version); err != nil {
			return err
		}
	}
	return firstErr
}

func (s *Store) syncOrder(ctx context.Context, id int64) error {
	// Read the header and items from one consistent shop snapshot.
	source, err := s.Pool.BeginTx(ctx, pgx.TxOptions{IsoLevel: pgx.RepeatableRead, AccessMode: pgx.ReadOnly})
	if err != nil {
		return err
	}
	defer source.Rollback(ctx)
	var o webOrder
	err = source.QueryRow(ctx, `SELECT id,order_code,status,buyer_name,buyer_email,buyer_phone,document_number,country,region,city,address,shipping_agency,payment_method,COALESCE(customer_notes,''),COALESCE(shipping_tracking,''),subtotal,shipping_cost,amount,created_at FROM orders WHERE id=$1`, id).Scan(&o.id, &o.code, &o.status, &o.name, &o.email, &o.phone, &o.document, &o.country, &o.region, &o.city, &o.address, &o.agency, &o.payment, &o.notes, &o.tracking, &o.subtotal, &o.shipping, &o.total, &o.created)
	if err != nil {
		return err
	}
	var customerID int64
	if err = source.QueryRow(ctx, `SELECT id FROM customers WHERE lower(email)=lower($1) ORDER BY id LIMIT 1`, o.email).Scan(&customerID); err != nil {
		return fmt.Errorf("buyer account missing: %w", err)
	}
	customer, err := s.FindCustomerByID(ctx, customerID)
	if err != nil {
		return err
	}
	if err = s.syncCRMCustomer(ctx, customer); err != nil {
		return err
	}
	rows, err := source.Query(ctx, `SELECT product_slug,product_name||CASE WHEN selected_color<>'' THEN ' · Color: '||selected_color ELSE '' END||CASE WHEN selected_size<>'' THEN ' · Talla: '||selected_size ELSE '' END,quantity,unit_price FROM order_items WHERE order_id=$1 ORDER BY id`, id)
	if err != nil {
		return err
	}
	type line struct {
		slug, name string
		quantity   int
		price      float64
	}
	var lines []line
	for rows.Next() {
		var l line
		if err = rows.Scan(&l.slug, &l.name, &l.quantity, &l.price); err != nil {
			rows.Close()
			return err
		}
		lines = append(lines, l)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	if len(lines) == 0 {
		return fmt.Errorf("order without items")
	}
	tx, err := s.CRM.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	state := webToERPStatus(o.status)
	if _, err = tx.Exec(ctx, `INSERT INTO pedidos(codigo_pedido,fecha_hora_recepcion,codigo_cliente,canal_ingreso,moneda_codigo,condicion_pago,estado) VALUES($1,$2,$3,'WEB','PEN',$4,$5) ON CONFLICT(codigo_pedido) DO NOTHING`, o.code, o.created, fmt.Sprintf("WEB-%d", customerID), o.payment, state); err != nil {
		return err
	}
	var previousWeb, previousERP, currentERP string
	err = tx.QueryRow(ctx, `SELECT w.estado_web,w.ultimo_estado_erp,p.estado FROM web_pedidos w JOIN pedidos p USING(codigo_pedido) WHERE codigo_pedido=$1 FOR UPDATE OF w,p`, o.code).Scan(&previousWeb, &previousERP, &currentERP)
	if err != nil && !errors.Is(err, pgx.ErrNoRows) {
		return err
	}
	if previousWeb != "" && previousWeb != o.status {
		if currentERP != previousERP {
			return fmt.Errorf("concurrent order status conflict")
		}
		if _, err = tx.Exec(ctx, `UPDATE pedidos SET estado=$1 WHERE codigo_pedido=$2`, state, o.code); err != nil {
			return err
		}
	} else if previousWeb != "" {
		state = previousERP
	}
	if _, err = tx.Exec(ctx, `INSERT INTO web_pedidos(codigo_pedido,web_order_id,estado_web,ultimo_estado_erp,comprador,correo,telefono,documento,pais,region,ciudad,direccion,agencia,metodo_pago,notas,subtotal,envio,total,seguimiento) VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19) ON CONFLICT(codigo_pedido) DO UPDATE SET estado_web=EXCLUDED.estado_web,ultimo_estado_erp=EXCLUDED.ultimo_estado_erp,seguimiento=EXCLUDED.seguimiento,sincronizado_el=now()`, o.code, o.id, o.status, state, o.name, o.email, o.phone, o.document, o.country, o.region, o.city, o.address, o.agency, o.payment, o.notes, o.subtotal, o.shipping, o.total, o.tracking); err != nil {
		return err
	}
	// Lines are immutable after checkout; retries must not erase reservations or production edits.
	// ON CONFLICT keeps the bridge idempotent when the ERP already holds a line from an earlier
	// attempt (e.g. pedidos/pedido_detalle exist but the web_pedidos mirror row does not).
	if previousWeb == "" {
		for n, l := range lines {
			var code string
			if err = tx.QueryRow(ctx, `SELECT codigo_producto FROM web_catalogo_snapshot WHERE slug=$1`, l.slug).Scan(&code); err != nil {
				return fmt.Errorf("product link missing: %w", err)
			}
			if _, err = tx.Exec(ctx, `INSERT INTO pedido_detalle(codigo_pedido,item,codigo_producto,descripcion,cantidad,unidad_codigo,precio_unitario) VALUES($1,$2,$3,$4,$5,'UNIDAD',$6) ON CONFLICT (codigo_pedido,item) DO NOTHING`, o.code, n+1, code, l.name, l.quantity, l.price); err != nil {
				return err
			}
		}
	}
	// El checkout ya descontó estas unidades del saldo vendible de la tienda.
	// El ERP refleja la reserva al importar cualquier estado activo, incluso
	// mientras el pago sigue pendiente. Las llamadas son idempotentes.
	if o.status == "cancelado" {
		if previousWeb != "" && previousWeb != o.status {
			if err = releaseImportedWebOrder(ctx, tx, o.code); err != nil {
				return fmt.Errorf("release canceled web order stock: %w", err)
			}
		}
	} else {
		if err = reserveImportedWebOrder(ctx, tx, o.code); err != nil {
			return fmt.Errorf("reserve web order stock: %w", err)
		}
		if o.status == "enviado" || o.status == "entregado" {
			if err = dispatchImportedWebOrder(ctx, tx, o.code); err != nil {
				return fmt.Errorf("dispatch web order stock: %w", err)
			}
		}
	}
	return tx.Commit(ctx)
}

// These small SQL helpers mirror the ERP's idempotent stock movements inside
// the same transaction that imports the web order and its detail lines.
func reserveImportedWebOrder(ctx context.Context, tx pgx.Tx, order string) error {
	rows, err := tx.Query(ctx, `SELECT item,codigo_producto,cantidad FROM pedido_detalle WHERE codigo_pedido=$1 ORDER BY item`, order)
	if err != nil {
		return err
	}
	type line struct {
		item    int
		product string
		qty     float64
	}
	var lines []line
	for rows.Next() {
		var l line
		if err = rows.Scan(&l.item, &l.product, &l.qty); err != nil {
			rows.Close()
			return err
		}
		lines = append(lines, l)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	for _, l := range lines {
		if l.qty <= 0 {
			continue
		}
		var exists int
		if err = tx.QueryRow(ctx, `SELECT count(*) FROM stock_producto_movimientos WHERE codigo_pedido=$1 AND item=$2 AND tipo='RESERVA'`, order, l.item).Scan(&exists); err != nil {
			return err
		}
		if exists > 0 {
			continue
		}
		if _, err = tx.Exec(ctx, `INSERT INTO stock_productos(codigo_producto,unidades_disponibles) VALUES($1,0) ON CONFLICT(codigo_producto) DO NOTHING`, l.product); err != nil {
			return err
		}
		var available float64
		if err = tx.QueryRow(ctx, `SELECT unidades_disponibles FROM stock_productos WHERE codigo_producto=$1 FOR UPDATE`, l.product).Scan(&available); err != nil {
			return err
		}
		if available < l.qty {
			return fmt.Errorf("stock insuficiente para %s: disponibles %.0f, solicitadas %.0f", l.product, available, l.qty)
		}
		if _, err = tx.Exec(ctx, `UPDATE stock_productos SET unidades_disponibles=unidades_disponibles-$1,unidades_reservadas=unidades_reservadas+$1,actualizado_el=now() WHERE codigo_producto=$2`, l.qty, l.product); err != nil {
			return err
		}
		if _, err = tx.Exec(ctx, `INSERT INTO stock_producto_movimientos(codigo_pedido,item,codigo_producto,tipo,cantidad) VALUES($1,$2,$3,'RESERVA',$4)`, order, l.item, l.product, l.qty); err != nil {
			return err
		}
	}
	return nil
}

func dispatchImportedWebOrder(ctx context.Context, tx pgx.Tx, order string) error {
	rows, err := tx.Query(ctx, `SELECT item,codigo_producto,cantidad FROM pedido_detalle WHERE codigo_pedido=$1 ORDER BY item`, order)
	if err != nil {
		return err
	}
	type line struct {
		item    int
		product string
		qty     float64
	}
	var lines []line
	for rows.Next() {
		var l line
		if err = rows.Scan(&l.item, &l.product, &l.qty); err != nil {
			rows.Close()
			return err
		}
		lines = append(lines, l)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	for _, l := range lines {
		var exists int
		if err = tx.QueryRow(ctx, `SELECT count(*) FROM stock_producto_movimientos WHERE codigo_pedido=$1 AND item=$2 AND tipo='DESPACHO'`, order, l.item).Scan(&exists); err != nil {
			return err
		}
		if exists > 0 {
			continue
		}
		if _, err = tx.Exec(ctx, `UPDATE stock_productos SET unidades_reservadas=GREATEST(0,unidades_reservadas-$1),actualizado_el=now() WHERE codigo_producto=$2`, l.qty, l.product); err != nil {
			return err
		}
		if _, err = tx.Exec(ctx, `INSERT INTO stock_producto_movimientos(codigo_pedido,item,codigo_producto,tipo,cantidad) VALUES($1,$2,$3,'DESPACHO',$4)`, order, l.item, l.product, l.qty); err != nil {
			return err
		}
	}
	return nil
}

func releaseImportedWebOrder(ctx context.Context, tx pgx.Tx, order string) error {
	rows, err := tx.Query(ctx, `SELECT item,codigo_producto,cantidad FROM pedido_detalle WHERE codigo_pedido=$1 ORDER BY item`, order)
	if err != nil {
		return err
	}
	type line struct {
		item    int
		product string
		qty     float64
	}
	var lines []line
	for rows.Next() {
		var l line
		if err = rows.Scan(&l.item, &l.product, &l.qty); err != nil {
			rows.Close()
			return err
		}
		lines = append(lines, l)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	for _, l := range lines {
		var exists int
		if err = tx.QueryRow(ctx, `SELECT count(*) FROM stock_producto_movimientos WHERE codigo_pedido=$1 AND item=$2 AND tipo='LIBERACION'`, order, l.item).Scan(&exists); err != nil {
			return err
		}
		if exists > 0 {
			continue
		}
		var reserved float64
		if err = tx.QueryRow(ctx, `SELECT unidades_reservadas FROM stock_productos WHERE codigo_producto=$1 FOR UPDATE`, l.product).Scan(&reserved); err != nil {
			return err
		}
		release := l.qty
		if release > reserved {
			release = reserved
		}
		if release > 0 {
			if _, err = tx.Exec(ctx, `UPDATE stock_productos SET unidades_disponibles=unidades_disponibles+$1,unidades_reservadas=unidades_reservadas-$1,actualizado_el=now() WHERE codigo_producto=$2`, release, l.product); err != nil {
				return err
			}
			if _, err = tx.Exec(ctx, `INSERT INTO stock_producto_movimientos(codigo_pedido,item,codigo_producto,tipo,cantidad) VALUES($1,$2,$3,'LIBERACION',$4)`, order, l.item, l.product, release); err != nil {
				return err
			}
		}
	}
	return nil
}

func (s *Store) syncERPOrderProgress(ctx context.Context) error {
	trackingRows, err := s.CRM.Query(ctx, `SELECT web_order_id,codigo_pedido,seguimiento_solicitado FROM web_pedidos WHERE seguimiento_solicitado IS NOT NULL`)
	if err != nil {
		return err
	}
	type trackingUpdate struct {
		id          int64
		code, value string
	}
	var updates []trackingUpdate
	for trackingRows.Next() {
		var u trackingUpdate
		if err = trackingRows.Scan(&u.id, &u.code, &u.value); err != nil {
			trackingRows.Close()
			return err
		}
		updates = append(updates, u)
	}
	trackingRows.Close()
	if err = trackingRows.Err(); err != nil {
		return err
	}
	for _, u := range updates {
		if _, err = s.Pool.Exec(ctx, `UPDATE orders SET shipping_tracking=$1,updated_at=now() WHERE id=$2 AND shipping_tracking IS DISTINCT FROM $1`, u.value, u.id); err != nil {
			return err
		}
		if _, err = s.CRM.Exec(ctx, `UPDATE web_pedidos SET seguimiento=$1,seguimiento_solicitado=NULL WHERE codigo_pedido=$2 AND seguimiento_solicitado=$1`, u.value, u.code); err != nil {
			return err
		}
	}
	rows, err := s.CRM.Query(ctx, `SELECT w.web_order_id,w.codigo_pedido,p.estado,w.estado_web,w.ultimo_estado_erp,COALESCE((SELECT sum(ap.monto_aplicado) FROM aplicaciones_pago ap JOIN comprobantes_pago cp USING(codigo_pago) WHERE ap.codigo_pedido=p.codigo_pedido AND cp.estado IN ('PAGADO','CONCILIADO','PARCIAL') AND cp.moneda_codigo=p.moneda_codigo),0),w.total FROM web_pedidos w JOIN pedidos p USING(codigo_pedido) ORDER BY w.sincronizado_el LIMIT 500`)
	if err != nil {
		return err
	}
	type progress struct {
		id                         int64
		code, state, web, previous string
		paid, total                float64
	}
	var items []progress
	for rows.Next() {
		var p progress
		if err = rows.Scan(&p.id, &p.code, &p.state, &p.web, &p.previous, &p.paid, &p.total); err != nil {
			rows.Close()
			return err
		}
		items = append(items, p)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	for _, p := range items {
		current := p.web
		if current == "pendiente_pago" && p.total > 0 && p.paid+.001 >= p.total {
			current = "pagado"
		}
		target := erpToWebStatus(p.state, current)
		if p.state != p.previous {
			if err = s.syncERPStockTransition(ctx, p.code, p.state); err != nil {
				return fmt.Errorf("ERP order stock %s: %w", p.code, err)
			}
		}
		if target != p.web {
			if err = s.setSyncedOrderStatus(ctx, p.id, p.web, target); err != nil {
				return err
			}
		}
		if p.state != p.previous || target != p.web {
			if _, err = s.CRM.Exec(ctx, `UPDATE web_pedidos SET estado_web=$1,ultimo_estado_erp=$2,sincronizado_el=now() WHERE codigo_pedido=$3 AND ultimo_estado_erp=$4 AND estado_web=$5`, target, p.state, p.code, p.previous, p.web); err != nil {
				return err
			}
		}
	}
	return nil
}

func (s *Store) syncERPStockTransition(ctx context.Context, order, state string) error {
	if state != "CANCELADO" && state != "DESPACHADO" && state != "ENTREGADO" {
		return nil
	}
	tx, err := s.CRM.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	if state == "CANCELADO" {
		err = releaseImportedWebOrder(ctx, tx, order)
	} else {
		if err = reserveImportedWebOrder(ctx, tx, order); err == nil {
			err = dispatchImportedWebOrder(ctx, tx, order)
		}
	}
	if err != nil {
		return err
	}
	return tx.Commit(ctx)
}

func (s *Store) setSyncedOrderStatus(ctx context.Context, id int64, expected, target string) error {
	tx, err := s.Pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	var current string
	var committed, released *time.Time
	if err = tx.QueryRow(ctx, `SELECT status,inventory_committed_at,inventory_released_at FROM orders WHERE id=$1 FOR UPDATE`, id).Scan(&current, &committed, &released); err != nil {
		return err
	}
	if current == target {
		return nil
	}
	if current != expected {
		return fmt.Errorf("web order changed concurrently")
	}
	if target == "cancelado" && committed != nil && released == nil {
		// Same lock order as checkout. Cancellation restores each reservation exactly once.
		locked, err := tx.Query(ctx, `SELECT p.slug FROM products p WHERE p.slug IN(SELECT product_slug FROM order_items WHERE order_id=$1) ORDER BY p.slug FOR UPDATE`, id)
		if err != nil {
			return err
		}
		for locked.Next() {
		}
		locked.Close()
		if err = locked.Err(); err != nil {
			return err
		}
		if _, err = tx.Exec(ctx, `UPDATE products p SET stock=p.stock+x.quantity FROM (SELECT product_slug,sum(quantity)::int quantity FROM order_items WHERE order_id=$1 GROUP BY product_slug ORDER BY product_slug) x WHERE p.slug=x.product_slug`, id); err != nil {
			return err
		}
		if _, err = tx.Exec(ctx, `UPDATE orders SET inventory_released_at=now() WHERE id=$1`, id); err != nil {
			return err
		}
	}
	if _, err = tx.Exec(ctx, `UPDATE orders SET status=$1,updated_at=now() WHERE id=$2`, target, id); err != nil {
		return err
	}
	if _, err = tx.Exec(ctx, `INSERT INTO order_status_history(order_id,from_status,to_status,notes,actor_name) VALUES($1,$2,$3,'Actualizado desde ERP; pagos basados en aplicaciones registradas','ERP Ascencio')`, id, current, target); err != nil {
		return err
	}
	return tx.Commit(ctx)
}

// Stable codes deliberately avoid customer PII in URLs and identifiers.
func validWebOrderCode(code string) bool { return strings.HasPrefix(code, "ASC-") && len(code) <= 40 }
