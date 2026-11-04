# Material histórico

Estos archivos se conservan solo como referencia. **No son la fuente de verdad**
del sistema actual.

## `schema-sqlite-obsoleto.sql`

Esquema original del ERP pensado para SQLite. El proyecto migró a PostgreSQL y
el esquema real se crea y actualiza desde `Backend-Trazabilidad` (migraciones en
Go) y desde `database/init/` para una instalación nueva. No lo ejecutes: usa
tipos y dialecto que PostgreSQL no acepta tal cual y su contenido ya está
desfasado respecto a las tablas actuales.

Si necesitas reconstruir una base desde cero, usa:

- `database/init/01_cmr_ascencio.sql` → base `CRM_Ascencio` (ERP).
- `database/init/02_ascencio_schema.sql` y `03_ascencio_seed.sql` → base `ascencio` (tienda).
