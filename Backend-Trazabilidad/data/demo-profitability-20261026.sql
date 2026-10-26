-- Simulación de rentabilidad para pruebas locales. No son compras reales.
-- Precios de hilo en USD/kg; las recetas usan gramos por prenda.
BEGIN;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM erp_datos_cargados WHERE version = 'demo-rentabilidad-20261026') THEN
    RAISE NOTICE 'La simulación de rentabilidad ya fue cargada.';
    RETURN;
  END IF;

  INSERT INTO compras(codigo_compra,codigo_proveedor,fecha_compra,moneda_codigo,estado,observaciones)
  VALUES
    ('COM-DEMO-RENT-01','PRV-INCA','2026-10-20','USD','RECIBIDA','SIMULACIÓN · precios referenciales para calcular rentabilidad'),
    ('COM-DEMO-RENT-02','PRV-MICHELL','2026-10-20','USD','RECIBIDA','SIMULACIÓN · precios referenciales para calcular rentabilidad');

  INSERT INTO compra_materias_detalle(codigo_compra,codigo_hilo,cantidad_kg,precio_kg,recibido_kg)
  VALUES
    ('COM-DEMO-RENT-01','HIL-INCA-01-02',25,42.00,25), -- MUHU 2/16
    ('COM-DEMO-RENT-01','HIL-INCA-03-01',20,58.00,20), -- PUJPU LIGHT
    ('COM-DEMO-RENT-02','HIL-MICHELL-17-01',20,95.00,20), -- BABY ALPACA 2/16
    ('COM-DEMO-RENT-02','HIL-MICHELL-18-01',25,48.00,25), -- FS ALPACA 2/16
    ('COM-DEMO-RENT-02','HIL-MICHELL-19-01',15,35.00,15); -- CHIA 2/32

  -- Recetas sintéticas: porcentaje informativo y gramos reales de consumo.
  INSERT INTO producto_composicion(codigo_producto,codigo_materia,porcentaje,es_principal,gramos_por_prenda,merma_gramos)
  VALUES
    ('WEB-P-1','HIL-INCA-01-02',70,1,180,9),
    ('WEB-P-1','HIL-INCA-03-01',30,0,77,4),
    ('WEB-P-2','HIL-MICHELL-17-01',75,1,360,18),
    ('WEB-P-2','HIL-MICHELL-18-01',25,0,120,6),
    ('WEB-P-4','HIL-MICHELL-17-01',100,1,85,4)
  ON CONFLICT(codigo_producto,codigo_materia) DO UPDATE SET
    porcentaje=EXCLUDED.porcentaje,
    es_principal=EXCLUDED.es_principal,
    gramos_por_prenda=EXCLUDED.gramos_por_prenda,
    merma_gramos=EXCLUDED.merma_gramos;

  INSERT INTO erp_datos_cargados(version) VALUES ('demo-rentabilidad-20261026');
END $$;

COMMIT;
