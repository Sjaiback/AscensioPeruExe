# Ascencio Perú · Backend (Go)

Backend web de **Ascencio Perú**, tienda textil y de accesorios, migrado desde PHP a Go.
Genera HTML en el servidor (Go `html/template`) sobre **PostgreSQL** con integraciones
de correos, OAuth social, consultas DNI/RUC y mapas.

## Requisitos

- Go 1.24+
- PostgreSQL 14+

## Puesta en marcha

1. Clona el repo y crea tu entorno:

   ```sh
   cp .env.example .env   # configura los valores reales (ver .env.example)
   ```

2. Crea la base de datos y aplica el esquema y los datos semilla:

   ```sh
   psql -U postgres -c "CREATE DATABASE ascencio;"
   psql -U postgres -d ascencio -f database/schema.sql
   psql -U postgres -d ascencio -f database/seed.sql
   ```

3. Compila y ejecuta:

   ```sh
   go build -o bin/api ./cmd/api
   ./bin/api
   ```

   El servidor escucha en `PORT` (8080 por defecto). Las migraciones de esquema
   (p. ej. la columna `google_email` de clientes) se aplican automáticamente al arrancar.

## Estructura

```
cmd/api/            — punto de entrada y rutas
internal/config/    — configuración desde variables de entorno (.env)
internal/handlers/  — handlers HTTP y plantillas
internal/store/     — acceso a datos (PostgreSQL con pgx)
internal/session/   — cookies firmadas + CSRF
internal/mailer/    — envío de correos SMTP
internal/providers/ — integraciones externas (DNI/RUC, Nominatim, OAuth social)
internal/i18n/      — textos y monedas por idioma
internal/locate/    — países y envío internacional
database/           — schema.sql y seed.sql
web/                — plantillas .gohtml, CSS y JS
```

## API para el frontend Next/React

El frontend de `D:\TallerTextilAscensio\frontend` usa estos endpoints sobre la
misma sesión firmada del backend:

- `GET /api/v1/products` y `GET /api/v1/products/{slug}` — catálogo PostgreSQL.
- `GET /api/v1/session` — cliente autenticado, CSRF y carrito.
- `POST /api/v1/auth/login` y `POST /api/v1/auth/logout` — acceso de clientes.
- `POST /api/v1/cart` — sincronización del carrito React con la sesión Go.

En desarrollo, Next reenvía `/backend-api/*`, `/backend-integrations/*`,
`/backend-assets/*` y `/backend-pages/*` hacia este servidor Go. El checkout
React publica en `/backend-pages/checkout` para reutilizar validaciones,
inventario y creación de pedidos del backend.

## Integraciones (todas opcionales, degradan sin configurar)

| Servicio | Para qué | Configuración |
| --- | --- | --- |
| SMTP | Confirmaciones de pedido, contacto, exportación, reclamaciones | `SMTP_*`, `MAIL_*` |
| Google OAuth | Botón "Continuar con Google" en acceso | `GOOGLE_CLIENT_ID/SECRET` + callback `http://localhost:3000/backend-pages/cliente-acceso/google/callback` |
| GitHub OAuth | Botón GitHub en acceso | `GITHUB_CLIENT_ID/SECRET` + callback `http://localhost:3000/backend-pages/cliente-acceso/github/callback` |
| Facebook OAuth | Botón Facebook en acceso | `FACEBOOK_CLIENT_ID/SECRET` + callback `http://localhost:3000/backend-pages/cliente-acceso/facebook/callback` |
| APISPERU | Autocompletar DNI/RUC en registro, cuenta, checkout y reclamaciones | `DNIRUC_TOKEN`, `DNIRUC_BASE` |
| OpenStreetMap Nominatim | Autocompletado de direcciones y mapas (OpenStreetMap) | `NOMINATIM_*`, `ATELIER_*` |

Con `SMTP_ENABLED=false` (el valor de desarrollo), cada pedido deja una línea
`[smtp simulation]` en los logs y la confirmación muestra que el correo fue
simulado. Al completar `SMTP_*` y activar SMTP, se envía de forma real.

## Seguridad

- Las credenciales viven en `.env` (ignorado por git). No las subas al repositorio.
- Usa un `SESSION_SECRET` largo y aleatorio en producción.

La colección lista para importar en Postman está en
`docs/Ascencio-API.postman_collection.json`.
