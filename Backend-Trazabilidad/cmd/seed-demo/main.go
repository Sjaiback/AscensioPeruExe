// Inserts a clearly labelled, isolated demo chain into the configured ERP database.
// Existing business records are never updated; one transaction makes the seed atomic.
package main

import (
	"context"
	"database/sql"
	"flag"
	"fmt"
	"log"
	"os"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"
)

func main() {
	apply := flag.Bool("apply", false, "insert the synthetic scenario")
	flag.Parse()
	dsn := os.Getenv("ERP_DEMO_DSN")
	if dsn == "" {
		log.Fatal("Set ERP_DEMO_DSN; no credentials are embedded")
	}
	db, err := sql.Open("pgx", dsn)
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	if !*apply {
		for _, table := range []string{"proveedores", "clientes", "productos", "compras", "lotes", "pedidos", "lote_relaciones", "movimientos_inventario"} {
			var count int
			if err = db.QueryRowContext(ctx, "SELECT count(*) FROM "+table).Scan(&count); err != nil {
				log.Fatal(err)
			}
			fmt.Printf("%s: %d registros\n", table, count)
		}
		return
	}
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		log.Fatal(err)
	}
	defer tx.Rollback()
	if _, err = tx.ExecContext(ctx, "SELECT pg_advisory_xact_lock(2026100702)"); err != nil {
		log.Fatal(err)
	}
	var present bool
	if err = tx.QueryRowContext(ctx, "SELECT EXISTS(SELECT 1 FROM pedidos WHERE codigo_pedido='DEMO-PED-001')").Scan(&present); err != nil {
		log.Fatal(err)
	}
	if present {
		completeDemo(ctx, tx)
		if err = tx.Commit(); err != nil {
			log.Fatal(err)
		}
		fmt.Println("Escenario DEMO completo verificado: reservas, despachos y pagos simulados; sin duplicados.")
		return
	}
	exec := func(query string, args ...any) {
		if _, err := tx.ExecContext(ctx, query, args...); err != nil {
			log.Fatalf("Demo transaction failed (no business records committed): %v", err)
		}
	}
	exec(`INSERT INTO unidades_medida(codigo,nombre) VALUES('KG','Kilogramo'),('UNIDAD','Unidad') ON CONFLICT DO NOTHING`)
	exec(`INSERT INTO monedas(codigo,nombre) VALUES('PEN','Sol peruano'),('USD','Dólar estadounidense') ON CONFLICT DO NOTHING`)
	exec(`INSERT INTO paises(codigo_iso2,nombre) VALUES('PE','Perú') ON CONFLICT DO NOTHING`)
	exec(`INSERT INTO areas(codigo_area,nombre) VALUES('DEMO-PRO','DEMO · Producción'),('DEMO-LOG','DEMO · Almacén'),('DEMO-COM','DEMO · Ventas')`)
	exec(`INSERT INTO cargos(codigo_cargo,nombre) VALUES('DEMO-TEJ','DEMO · Tejedor'),('DEMO-ALM','DEMO · Almacenero'),('DEMO-VEN','DEMO · Vendedor')`)
	for i, entry := range [][4]string{{"Lucía", "Demo", "DEMO-TEJ", "DEMO-PRO"}, {"Mateo", "Demo", "DEMO-ALM", "DEMO-LOG"}, {"Sofía", "Demo", "DEMO-VEN", "DEMO-COM"}} {
		code := fmt.Sprintf("DEMO-TR-%03d", i+1)
		role := fmt.Sprintf("DEMO-ROL-%03d", i+1)
		exec(`INSERT INTO trabajadores(codigo_trabajador,nombres,apellidos,tipo_vinculo,fecha_ingreso,estado_actual,correo_canal_interno,sueldo_mensual,moneda_sueldo) VALUES($1,$2,$3,'PLANILLA','2026-10-01','TRABAJA',$4,$5,'PEN')`, code, entry[0], entry[1], fmt.Sprintf("trabajador%d@example.invalid", i+1), 1500+i*250)
		exec(`INSERT INTO roles(codigo_rol,codigo_cargo,codigo_area,nivel,descripcion) VALUES($1,$2,$3,3,'DEMO · Asignación sintética de trazabilidad')`, role, entry[2], entry[3])
		exec(`INSERT INTO trabajador_roles(codigo_trabajador,codigo_rol,fecha_desde,es_principal) VALUES($1,$2,'2026-10-01',1)`, code, role)
	}
	exec(`INSERT INTO ubicaciones_inventario(codigo_ubicacion,nombre,descripcion) VALUES('DEMO-MP','DEMO · Almacén de hilos','Datos sintéticos: no representan existencias reales'),('DEMO-PT','DEMO · Almacén de prendas','Datos sintéticos: no representan existencias reales')`)
	for i, name := range []string{"DEMO · Hilados Sierra", "DEMO · Fibras Andinas"} {
		exec(`INSERT INTO proveedores(codigo_proveedor,razon_social_nombres,tipo_proveedor,estado,fecha_registro,moneda_codigo,nivel_criticidad,observaciones) VALUES($1,$2,'MATERIA_PRIMA','ACTIVO','2026-10-01','USD','MEDIO','DEMO · Proveedor ficticio, sin RUC real')`, fmt.Sprintf("DEMO-PRV-%03d", i+1), name)
	}
	for i, name := range []string{"Valeria", "Diego", "Camila"} {
		code := fmt.Sprintf("DEMO-CLI-%03d", i+1)
		exec(`INSERT INTO clientes(codigo_cliente,razon_social,tipo_cliente,estado,mercado_pais_destino,moneda_habitual,canal_venta,fecha_registro,observaciones,perfil_cliente,nombres,apellidos) VALUES($1,NULL,'CONSUMIDOR','ACTIVO','PE','PEN','DIRECTO','2026-10-01','DEMO · Cliente ficticio para pruebas','B2C',$2,'Demo')`, code, name)
		exec(`INSERT INTO cliente_contactos(codigo_cliente,nombre,correo,es_principal) VALUES($1,$2,$3,1)`, code, name+" Demo", fmt.Sprintf("cliente%d@example.invalid", i+1))
		exec(`INSERT INTO cliente_direcciones(codigo_cliente,tipo_direccion,direccion,ciudad,pais_codigo,es_vigente) VALUES($1,'PRINCIPAL','DEMO · Dirección sintética de prueba','Huancayo','PE',1)`, code)
	}
	products := []struct {
		name, category, hilo, fibers, composition string
		provider                                  int
		kg, used, price, units                    float64
	}{
		{"DEMO · Ruana Aurora", "RUA", "Baby alpaca NM 2/16", `[{"name":"Baby Alpaca","percent":100}]`, "100% Baby Alpaca", 1, 20, 6, 38, 20},
		{"DEMO · Poncho Sierra", "PON", "Mezcla baby alpaca NM 2/28", `[{"name":"Baby Alpaca","percent":70},{"name":"Merino Wool","percent":30}]`, "70% Baby Alpaca / 30% Merino Wool", 1, 15, 4, 32, 12},
		{"DEMO · Chal Valle", "CHA", "Alpaca y merino NM 2/16", `[{"name":"Alpaca","percent":50},{"name":"Merino Wool","percent":50}]`, "50% Alpaca / 50% Merino Wool", 2, 10, 3, 26, 15},
	}
	for i, p := range products {
		n := i + 1
		provider := fmt.Sprintf("DEMO-PRV-%03d", p.provider)
		hilo := fmt.Sprintf("DEMO-HIL-%03d", n)
		product := fmt.Sprintf("DEMO-PRD-%03d", n)
		purchase := fmt.Sprintf("DEMO-COM-%03d", n)
		raw := fmt.Sprintf("DEMO-LOT-MP-%03d", n)
		finished := fmt.Sprintf("DEMO-LOT-PT-%03d", n)
		var category any
		var exists bool
		if err = tx.QueryRowContext(ctx, "SELECT EXISTS(SELECT 1 FROM familias_producto WHERE codigo=$1)", p.category).Scan(&exists); err != nil {
			log.Fatal(err)
		}
		if exists {
			category = p.category
		}
		exec(`INSERT INTO productos(codigo_producto,nombre_comercial,familia_codigo,coleccion_temporada,estado,unidad_inventario,sku_interno,fecha_alta) VALUES($1,$2,$3,'DEMO · Colección sintética','ACTIVO','UNIDAD',$1,'2026-10-01')`, product, p.name, category)
		exec(`INSERT INTO materias_primas(codigo_materia,nombre,unidad_base) VALUES($1,$2,'KG')`, hilo, "DEMO · "+p.hilo)
		measure := "2/16"
		if n == 2 {
			measure = "2/28"
		}
		exec(`INSERT INTO hilos_catalogo(codigo_hilo,codigo_proveedor,nombre,composicion_original,composicion,fibras,medida_original,medida,fuente) VALUES($1,$2,$3,$4,$4,$5::jsonb,$6,$7,'DEMO · Catálogo ficticio de pruebas')`, hilo, provider, "DEMO · "+p.hilo, p.composition, p.fibers, "NM "+measure, measure)
		exec(`INSERT INTO producto_composicion(codigo_producto,codigo_materia,porcentaje,es_principal) VALUES($1,$2,100,1)`, product, hilo)
		exec(`INSERT INTO compras(codigo_compra,codigo_proveedor,fecha_compra,moneda_codigo,estado,observaciones) VALUES($1,$2,'2026-10-02','USD','RECIBIDA','DEMO · Compra y recepción simuladas, no reales')`, purchase, provider)
		var item int64
		if err = tx.QueryRowContext(ctx, `INSERT INTO compra_materias_detalle(codigo_compra,codigo_hilo,cantidad_kg,precio_kg,recibido_kg) VALUES($1,$2,$3,$4,$3) RETURNING id`, purchase, hilo, p.kg, p.price).Scan(&item); err != nil {
			log.Fatal(err)
		}
		exec(`INSERT INTO lotes(codigo_lote,tipo_lote,codigo_materia,fecha_produccion_recepcion,cantidad_inicial,unidad_codigo,estado) VALUES($1,'MATERIA_PRIMA',$2,'2026-10-03 09:00', $3,'KG','DISPONIBLE')`, raw, hilo, p.kg)
		exec(`INSERT INTO lote_proveedores(codigo_lote,codigo_proveedor) VALUES($1,$2)`, raw, provider)
		exec(`INSERT INTO hilo_lote_detalle(codigo_lote,color,lote_proveedor,compra_item,precio_kg,moneda) VALUES($1,'DEMO · Natural',$2,$3,$4,'USD')`, raw, fmt.Sprintf("DEMO-SUP-%03d", n), item, p.price)
		exec(`INSERT INTO abastecimientos(fecha,codigo_proveedor,lote_origen,cantidad,unidad_codigo,codigo_compra,estado) VALUES('2026-10-03',$1,$2,$3,'KG',$4,'RECIBIDO')`, provider, raw, p.kg, purchase)
		exec(`INSERT INTO inventario_saldos_iniciales(codigo_lote,codigo_ubicacion,cantidad_inicial,unidad_codigo) VALUES($1,'DEMO-MP',0,'KG')`, raw)
		exec(`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,responsable,referencia) VALUES('2026-10-03 09:00','RECEPCION_COMPRA','ENTRADA',$1,'DEMO-MP',$2,'KG','DEMO-TR-002',$3)`, raw, p.kg, purchase)
		exec(`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,responsable,referencia) VALUES('2026-10-04 09:00','CONSUMO_MATERIA_PRIMA','SALIDA',$1,'DEMO-MP',$2,'KG','DEMO-TR-001',$3)`, raw, p.used, "DEMO · Producción "+finished)
		exec(`INSERT INTO lotes(codigo_lote,tipo_lote,codigo_producto,fecha_produccion_recepcion,cantidad_inicial,unidad_codigo,estado) VALUES($1,'PRODUCTO_TERMINADO',$2,'2026-10-05 15:00',$3,'UNIDAD','DISPONIBLE')`, finished, product, p.units)
		exec(`INSERT INTO inventario_saldos_iniciales(codigo_lote,codigo_ubicacion,cantidad_inicial,unidad_codigo) VALUES($1,'DEMO-PT',0,'UNIDAD')`, finished)
		exec(`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,responsable,referencia) VALUES('2026-10-05 15:00','PRODUCCION','ENTRADA',$1,'DEMO-PT',$2,'UNIDAD','DEMO-TR-001','DEMO · Producción sintética')`, finished, p.units)
		exec(`INSERT INTO lote_relaciones(lote_destino,lote_origen,cantidad_usada,unidad_codigo) VALUES($1,$2,$3,'KG')`, finished, raw, p.used)
	}
	for i, order := range []struct {
		state           string
		quantity, price float64
	}{{"PREPARACION", 6, 220}, {"DESPACHADO", 4, 280}, {"COTIZADO", 3, 160}} {
		n := i + 1
		code := fmt.Sprintf("DEMO-PED-%03d", n)
		product := fmt.Sprintf("DEMO-PRD-%03d", n)
		lot := fmt.Sprintf("DEMO-LOT-PT-%03d", n)
		exec(`INSERT INTO pedidos(codigo_pedido,fecha_hora_recepcion,codigo_cliente,canal_ingreso,vendedor_responsable,moneda_codigo,condicion_pago,fecha_entrega_prevista,estado) VALUES($1,'2026-10-06 10:00',$2,'OTRO','DEMO-TR-003','PEN','DEMO · Simulación sin cobros reales','2026-10-09',$3)`, code, fmt.Sprintf("DEMO-CLI-%03d", n), order.state)
		exec(`INSERT INTO pedido_detalle(codigo_pedido,item,codigo_producto,descripcion,cantidad,unidad_codigo,precio_unitario) VALUES($1,1,$2,'DEMO · Pedido sintético de trazabilidad',$3,'UNIDAD',$4)`, code, product, order.quantity, order.price)
		if n < 3 {
			state := "RESERVADA"
			if n == 2 {
				state = "CONSUMIDA"
			}
			exec(`INSERT INTO reservas_inventario(codigo_reserva,codigo_pedido,item,codigo_lote,codigo_ubicacion,cantidad,estado) VALUES($1,$2,1,$3,'DEMO-PT',$4,$5)`, fmt.Sprintf("DEMO-RES-%03d", n), code, lot, order.quantity, state)
		}
		if n == 2 {
			exec(`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,responsable,referencia) VALUES('2026-10-07 09:00','DESPACHO','SALIDA',$1,'DEMO-PT',$2,'UNIDAD','DEMO-TR-002',$3)`, lot, order.quantity, code)
			exec(`INSERT INTO despachos(codigo_despacho,codigo_pedido,transportista_agente,fecha_despacho,destino,pais_destino,conformidad_entrega,responsable_cierre) VALUES('DEMO-DES-001',$1,'DEMO · Transportista ficticio','2026-10-07 09:00','DEMO · Destino ficticio','PE','PENDIENTE','DEMO-TR-002')`, code)
		}
	}
	// Verify balances before committing: entry and initial stock are not double counted.
	for _, expected := range []struct {
		lot   string
		stock float64
	}{{"DEMO-LOT-MP-001", 14}, {"DEMO-LOT-MP-002", 11}, {"DEMO-LOT-MP-003", 7}, {"DEMO-LOT-PT-001", 20}, {"DEMO-LOT-PT-002", 8}, {"DEMO-LOT-PT-003", 15}} {
		var actual float64
		if err = tx.QueryRowContext(ctx, "SELECT stock_actual FROM vw_existencias WHERE codigo_lote=$1", expected.lot).Scan(&actual); err != nil || actual != expected.stock {
			log.Fatalf("Stock verification failed for %s: %v, %v", expected.lot, actual, err)
		}
	}
	completeDemo(ctx, tx)
	if err = tx.Commit(); err != nil {
		log.Fatal(err)
	}
	fmt.Println("DEMO cargado: 3 pedidos completos con reservas, despachos y pagos simulados. Sin publicación web ni cobros reales.")
}

// Completes only the known synthetic orders. Repeated runs do not duplicate stock exits or payments.
func completeDemo(ctx context.Context, tx *sql.Tx) {
	exec := func(query string, args ...any) {
		if _, err := tx.ExecContext(ctx, query, args...); err != nil {
			log.Fatalf("DEMO completion failed; transaction not committed: %v", err)
		}
	}
	for i, entry := range []struct{ quantity, total float64 }{{6, 1320}, {4, 1120}, {3, 480}} {
		n := i + 1
		order := fmt.Sprintf("DEMO-PED-%03d", n)
		lot := fmt.Sprintf("DEMO-LOT-PT-%03d", n)
		payment := fmt.Sprintf("DEMO-PAG-%03d", n)
		var matches bool
		if err := tx.QueryRowContext(ctx, `SELECT EXISTS(SELECT 1 FROM pedidos WHERE codigo_pedido=$1 AND codigo_cliente=$2)`, order, fmt.Sprintf("DEMO-CLI-%03d", n)).Scan(&matches); err != nil || !matches {
			log.Fatal("The expected DEMO order/customer relationship is missing; no changes committed")
		}
		exec(`INSERT INTO reservas_inventario(codigo_reserva,codigo_pedido,item,codigo_lote,codigo_ubicacion,cantidad,estado) VALUES($1,$2,1,$3,'DEMO-PT',$4,'CONSUMIDA') ON CONFLICT(codigo_reserva) DO UPDATE SET estado='CONSUMIDA' WHERE reservas_inventario.codigo_pedido=EXCLUDED.codigo_pedido`, fmt.Sprintf("DEMO-RES-%03d", n), order, lot, entry.quantity)
		exec(`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,responsable,referencia) SELECT '2026-10-07 09:00','DESPACHO','SALIDA',$1,'DEMO-PT',$2,'UNIDAD','DEMO-TR-002',$3 WHERE NOT EXISTS(SELECT 1 FROM movimientos_inventario WHERE codigo_lote=$1 AND referencia=$3 AND tipo_movimiento='DESPACHO' AND sentido='SALIDA')`, lot, entry.quantity, order)
		// Order 002 already has DEMO-DES-001 from the original seed.
		dispatch := "DEMO-DES-001"
		if n != 2 {
			dispatch = fmt.Sprintf("DEMO-DES-PED-%03d", n)
		}
		exec(`INSERT INTO despachos(codigo_despacho,codigo_pedido,transportista_agente,fecha_despacho,destino,pais_destino,conformidad_entrega,responsable_cierre) VALUES($1,$2,'DEMO · Transportista ficticio','2026-10-07 09:00','DEMO · Entrega simulada en Huancayo','PE','SI','DEMO-TR-002') ON CONFLICT(codigo_despacho) DO UPDATE SET conformidad_entrega='SI' WHERE despachos.codigo_pedido=EXCLUDED.codigo_pedido`, dispatch, order)
		exec(`UPDATE pedidos SET estado='ENTREGADO' WHERE codigo_pedido=$1 AND codigo_cliente=$2`, order, fmt.Sprintf("DEMO-CLI-%03d", n))
		exec(`INSERT INTO comprobantes_pago(codigo_pago,tipo_documento,serie,numero,fecha_emision,fecha_pago,codigo_cliente,rol_contraparte,estado,concepto,base_imponible,impuestos,monto_total,moneda_codigo,tipo_cambio,medio_pago,cuenta_referencia_bancaria,responsable_registro) VALUES($1,'VOUCHER','DEMO',$2,'2026-10-07','2026-10-07',$3,'EMISOR','CONCILIADO','DEMO · Pago ficticio. Sin valor tributario ni cobro real',$4,0,$4,'PEN',1,'OTRO','DEMO · Referencia ficticia','DEMO-TR-003') ON CONFLICT(codigo_pago) DO NOTHING`, payment, fmt.Sprintf("%03d", n), fmt.Sprintf("DEMO-CLI-%03d", n), entry.total)
		exec(`INSERT INTO aplicaciones_pago(codigo_pago,codigo_pedido,monto_aplicado,fecha,conciliado_por) SELECT $1,$2,$3,'2026-10-07','DEMO-TR-003' WHERE NOT EXISTS(SELECT 1 FROM aplicaciones_pago WHERE codigo_pago=$1 AND codigo_pedido=$2)`, payment, order, entry.total)
		var stock float64
		expected := []float64{14, 8, 12}[i]
		if err := tx.QueryRowContext(ctx, `SELECT stock_actual FROM vw_existencias WHERE codigo_lote=$1`, lot).Scan(&stock); err != nil || stock != expected {
			log.Fatalf("DEMO stock mismatch for %s: %v (%v); not committed", lot, stock, err)
		}
	}
}
