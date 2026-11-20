BEGIN;

ALTER TABLE hilos_catalogo
    ADD COLUMN IF NOT EXISTS precio_catalogo_min_kg NUMERIC(14,4),
    ADD COLUMN IF NOT EXISTS precio_catalogo_max_kg NUMERIC(14,4),
    ADD COLUMN IF NOT EXISTS precio_catalogo_moneda TEXT REFERENCES monedas(codigo),
    ADD COLUMN IF NOT EXISTS precio_catalogo_actualizado DATE,
    ADD COLUMN IF NOT EXISTS precio_catalogo_fuente TEXT;

-- Public Inca Tops / Essentials Peru catalog. Prices are USD per kg (a 1 kg
-- cone); products whose price varies by color retain the published range.
UPDATE hilos_catalogo h SET
    precio_catalogo_min_kg=v.precio_min,
    precio_catalogo_max_kg=v.precio_max,
    precio_catalogo_moneda='USD',
    precio_catalogo_actualizado=DATE '2026-11-04',
    precio_catalogo_fuente=v.fuente
FROM (VALUES
 ('HIL-INCA-04-01',46.00,53.50,'https://stockserviceessentials.com/es-pe/products/alpaloop-5'),
 ('HIL-INCA-10-01',45.00,50.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-15-01',23.50,28.50,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-16-01',48.00,48.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=1'),
 ('HIL-INCA-16-02',49.00,49.00,'https://stockserviceessentials.com/es-pe/products/andes-tweed-woolen-spun-1-9'),
 ('HIL-INCA-02-01',45.50,50.50,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-11-01',117.00,117.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=1'),
 ('HIL-INCA-07-01',58.00,63.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-05-01',50.50,55.50,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-01-02',50.00,55.50,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-01-01',51.00,56.50,'https://stockserviceessentials.com/es-pe/products/muhu-2-28'),
 ('HIL-INCA-01-03',50.00,55.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-14-01',52.00,57.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-03-01',54.50,59.50,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-09-01',47.00,52.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=3'),
 ('HIL-INCA-12-01',62.00,67.00,'https://stockserviceessentials.com/es-pe/products/suri-air-1'),
 ('HIL-INCA-06-01',59.00,64.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2'),
 ('HIL-INCA-13-01',94.00,99.00,'https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=3')
) AS v(codigo_hilo,precio_min,precio_max,fuente)
WHERE h.codigo_hilo=v.codigo_hilo
  AND h.codigo_proveedor=(SELECT codigo_proveedor FROM proveedores WHERE ruc_documento='20100199743');

INSERT INTO erp_datos_cargados(version)
VALUES ('precios-inca-essentials-20261104')
ON CONFLICT (version) DO NOTHING;

COMMIT;
