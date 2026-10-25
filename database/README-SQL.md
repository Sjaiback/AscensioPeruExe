# SQL completo del sistema Ascencio Perú

El sistema utiliza dos bases PostgreSQL independientes:

- `CRM_Ascencio_schema_completo.sql`: ERP, CRM, inventario, compras, pedidos, pagos y personal.
- `ascencio_schema_completo.sql`: tienda web, clientes de la tienda, productos web y pedidos web.

Estos archivos contienen el esquema actualizado (tablas, índices, secuencias, vistas, funciones y restricciones), pero no incluyen clientes, pedidos, contraseñas, tokens ni otros datos privados del entorno local.

## Restauración

Crear las bases vacías y ejecutar:

```powershell
psql -h localhost -U postgres -d CRM_Ascencio -f database/CRM_Ascencio_schema_completo.sql
psql -h localhost -U postgres -d ascencio -f database/ascencio_schema_completo.sql
```

Después se pueden cargar los catálogos iniciales del proyecto desde `database/init/03_ascencio_seed.sql` y registrar los datos reales desde el ERP.

No subas los archivos `.env` reales. Usa los `.env.example` del proyecto y completa localmente las contraseñas y tokens.
