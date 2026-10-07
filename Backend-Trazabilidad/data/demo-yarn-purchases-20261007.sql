-- DEMOSTRACIÓN: cantidades, colores y precios inventados, no compras reales.
BEGIN;
SET LOCAL lock_timeout='15s';
SET LOCAL statement_timeout='120s';
SELECT pg_advisory_xact_lock(7102026);
DO $demo$
DECLARE
    item record;
    proveedor text;
    compra text;
    lote text;
    linea bigint;
BEGIN
    IF EXISTS(SELECT 1 FROM erp_datos_cargados WHERE version='demo-compras-hilos-20261007') THEN
        RAISE NOTICE 'Esta demostración ya fue cargada; no se duplican compras ni stock.';
        RETURN;
    END IF;
    IF EXISTS(SELECT 1 FROM compras WHERE codigo_compra IN ('COMP-DEMO-MP-20261007-INCA','COMP-DEMO-MP-20261007-MICHELL'))
       OR EXISTS(SELECT 1 FROM lotes WHERE codigo_lote LIKE 'LOT-DEMO-MP-20261007-%') THEN
        RAISE EXCEPTION 'Existen códigos reservados de esta demostración; revisar antes de cargar.';
    END IF;
    FOR item IN SELECT * FROM (VALUES
        (1,'INCA','20100199743','HIL-INCA-01-01',15.000,45.0000,'Crudo natural'),
        (2,'INCA','20100199743','HIL-INCA-02-01',12.000,32.0000,'Gris claro'),
        (3,'INCA','20100199743','HIL-INCA-10-01',10.000,38.0000,'Beige'),
        (4,'MICHELL','20100192650','HIL-MICHELL-17-01',16.000,44.0000,'Marfil'),
        (5,'MICHELL','20100192650','HIL-MICHELL-18-01',12.000,31.0000,'Marrón natural'),
        (6,'MICHELL','20100192650','HIL-MICHELL-19-01',10.000,35.0000,'Azul noche')
    ) AS v(orden,marca,ruc,hilo,kg,precio,color)
    LOOP
        SELECT h.codigo_proveedor INTO proveedor FROM hilos_catalogo h
        JOIN proveedores p ON p.codigo_proveedor=h.codigo_proveedor
        WHERE h.codigo_hilo=item.hilo AND p.ruc_documento=item.ruc AND p.moneda_codigo='USD';
        IF proveedor IS NULL THEN RAISE EXCEPTION 'Hilo o proveedor USD no encontrado: %',item.hilo; END IF;
        compra := 'COMP-DEMO-MP-20261007-'||item.marca;
        lote := 'LOT-DEMO-MP-20261007-'||lpad(item.orden::text,2,'0');
        INSERT INTO compras(codigo_compra,codigo_proveedor,fecha_compra,moneda_codigo,estado,observaciones)
        VALUES(compra,proveedor,current_date,'USD','RECIBIDA','DEMOSTRACIÓN / SIMULACIÓN. Compra y recepción ficticias solicitadas por el usuario. Cantidades, colores y precios de prueba; no corresponde a una factura, pago ni obligación real.')
        ON CONFLICT(codigo_compra) DO NOTHING;
        INSERT INTO compra_materias_detalle(codigo_compra,codigo_hilo,cantidad_kg,precio_kg,recibido_kg)
        VALUES(compra,item.hilo,item.kg,item.precio,item.kg) RETURNING id INTO linea;
        INSERT INTO lotes(codigo_lote,tipo_lote,codigo_materia,fecha_produccion_recepcion,cantidad_inicial,unidad_codigo,estado)
        VALUES(lote,'MATERIA_PRIMA',item.hilo,now(),item.kg,'KG','DISPONIBLE');
        INSERT INTO inventario_saldos_iniciales(codigo_lote,codigo_ubicacion,cantidad_inicial,unidad_codigo)
        VALUES(lote,'MP-PRINCIPAL',0,'KG');
        INSERT INTO lote_proveedores(codigo_lote,codigo_proveedor) VALUES(lote,proveedor);
        INSERT INTO hilo_lote_detalle(codigo_lote,color,lote_proveedor,compra_item,precio_kg,moneda)
        VALUES(lote,item.color,'DEMO / NO ES LOTE REAL - '||item.orden,linea,item.precio,'USD');
        INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,referencia)
        VALUES(now(),'RECEPCION_COMPRA','ENTRADA',lote,'MP-PRINCIPAL',item.kg,'KG',compra);
        INSERT INTO abastecimientos(fecha,codigo_proveedor,lote_origen,cantidad,unidad_codigo,codigo_compra,estado)
        VALUES(current_date,proveedor,lote,item.kg,'KG',compra,'RECIBIDO');
    END LOOP;
    IF (SELECT count(*) FROM lotes WHERE codigo_lote LIKE 'LOT-DEMO-MP-20261007-%') <> 6
       OR (SELECT COALESCE(sum(stock_actual),0) FROM vw_existencias WHERE codigo_lote LIKE 'LOT-DEMO-MP-20261007-%') <> 75 THEN
        RAISE EXCEPTION 'No coinciden los seis lotes y los 75 kg de demostración.';
    END IF;
    INSERT INTO erp_datos_cargados(version) VALUES('demo-compras-hilos-20261007');
END;
$demo$;
COMMIT;
