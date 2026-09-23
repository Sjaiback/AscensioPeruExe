-- Vistas derivadas del CRM (PostgreSQL), equivalentes a las de schema.sql
-- pero en dialecto PG: GROUP_CONCAT → string_agg, ROUND sobre double → ::numeric,
-- y vw_historial_cliente_pedidos expone las columnas que la UI consume
-- (fecha_pedido, total). Idempotente: se puede re-ejecutar.

DROP VIEW IF EXISTS vw_pedido_detalle;
CREATE VIEW vw_pedido_detalle AS
SELECT
    d.codigo_pedido,
    d.item,
    d.codigo_producto,
    p.nombre_comercial AS producto,
    d.descripcion,
    d.cantidad,
    d.unidad_codigo,
    d.precio_unitario,
    ROUND((d.cantidad * d.precio_unitario)::numeric, 2) AS subtotal
FROM pedido_detalle d
JOIN productos p ON p.codigo_producto = d.codigo_producto;

DROP VIEW IF EXISTS vw_comprobantes_saldo;
CREATE VIEW vw_comprobantes_saldo AS
SELECT
    c.codigo_pago,
    c.monto_total,
    COALESCE(SUM(a.monto_aplicado), 0) AS monto_aplicado,
    ROUND((c.monto_total - COALESCE(SUM(a.monto_aplicado), 0))::numeric, 2) AS saldo
FROM comprobantes_pago c
LEFT JOIN aplicaciones_pago a ON a.codigo_pago = c.codigo_pago
GROUP BY c.codigo_pago, c.monto_total;

DROP VIEW IF EXISTS vw_existencias;
CREATE VIEW vw_existencias AS
WITH movimientos AS (
    SELECT
        codigo_lote,
        codigo_ubicacion,
        SUM(CASE WHEN sentido = 'ENTRADA' THEN cantidad ELSE 0 END) AS entradas,
        SUM(CASE WHEN sentido = 'SALIDA' THEN cantidad ELSE 0 END) AS salidas
    FROM movimientos_inventario
    GROUP BY codigo_lote, codigo_ubicacion
)
SELECT
    si.codigo_lote,
    l.codigo_producto,
    l.codigo_materia,
    si.codigo_ubicacion,
    si.cantidad_inicial AS stock_inicial,
    COALESCE(m.entradas, 0) AS entradas,
    COALESCE(m.salidas, 0) AS salidas,
    si.cantidad_inicial + COALESCE(m.entradas, 0) - COALESCE(m.salidas, 0) AS stock_actual,
    si.unidad_codigo AS unidad,
    l.estado
FROM inventario_saldos_iniciales si
JOIN lotes l ON l.codigo_lote = si.codigo_lote
LEFT JOIN movimientos m
    ON m.codigo_lote = si.codigo_lote
   AND m.codigo_ubicacion = si.codigo_ubicacion;

DROP VIEW IF EXISTS vw_lote_ubicaciones_actuales;
CREATE VIEW vw_lote_ubicaciones_actuales AS
SELECT
    codigo_lote,
    codigo_ubicacion,
    stock_actual,
    unidad,
    estado
FROM vw_existencias
WHERE stock_actual > 0;

DROP VIEW IF EXISTS vw_historial_cliente_pedidos;
CREATE VIEW vw_historial_cliente_pedidos AS
SELECT
    p.codigo_cliente,
    p.codigo_pedido,
    CAST(p.fecha_hora_recepcion AS date) AS fecha_pedido,
    p.estado,
    COALESCE(SUM(d.cantidad * d.precio_unitario), 0) AS total
FROM pedidos p
LEFT JOIN pedido_detalle d ON d.codigo_pedido = p.codigo_pedido
GROUP BY p.codigo_cliente, p.fecha_hora_recepcion, p.codigo_pedido, p.estado;