# Ascencio Perú — Proyecto completo (monorepo)

## Desarrollo local (Windows)

El arranque local utiliza servicios por proceso y un ESB HTTP en el puerto 5000.
Consulta el [informe de implementación SOA](docs/INFORME-SOA-IMPLEMENTACION.md), sus diagramas y límites.
El estado está en `http://localhost:5000/soa/health` y los contratos en `http://localhost:5000/soa/openapi.json`.
La separación es transicional: los procesos comparten la base ERP y el puente comercial conserva una cola SQL durable.

Si PowerShell bloquea los scripts, habilítalos solo para esa sesión:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
```

Arranque y parada:

```powershell
./scripts/start-local.ps1            # arranca lo que falte
./scripts/start-local.ps1 -Restart   # recompila y reinicia todo
./scripts/stop-local.ps1             # detiene solo los procesos de este proyecto
```

Necesita PostgreSQL activo, Go, Node.js, las dependencias del frontend instaladas y los archivos privados `.env` configurados.

| Servicio | URL |
|---|---|
| Tienda web | `http://localhost:3000/es` |
| ERP / ESB | `http://localhost:5000` |
| API del ecommerce | `http://localhost:8080` |
| Servicios internos | `5100`–`5108` (loopback) |

### Acceso al ERP

El ERP exige sesión. En local el arranque deja **`admin` / `admin`** por defecto
para pruebas. El usuario se puede cambiar con `ERP_ADMIN_USER`.

- `SESSION_SECRET` (en `Backend-Ascencio/.env`, mínimo 32 caracteres) firma la
  cookie de sesión y se comparte con los procesos del ERP. Sin él, el arranque falla.
- `ERP_ADMIN_PASSWORD` fija la contraseña del administrador.
- `ERP_AUTH=off` desactiva la autenticación. Es una salida explícita para demos:
  no la uses fuera de un equipo aislado.
- Roles: `admin` (todo), `operador` (todo salvo usuarios y auditoría) y `consulta`
  (solo lectura). Se gestionan en `/usuarios`; la actividad queda registrada en
  `/auditoria`.

Si quieres una contraseña fuerte en lugar de `admin`:

```powershell
./scripts/start-local.ps1 -Restart -Secure
```

Ese modo genera una clave, la imprime solo la primera vez y la guarda en
`.local-runtime/soa/erp-admin-password.txt`. Los cambios que hagas en
`/cuenta/contrasena` se conservan. Si la olvidaste, reinicia con
`-Restart -Secure -ResetAdmin` para volver a la del archivo.

En el modo por defecto (`admin` / `admin`) cada arranque restablece esa misma
credencial, así que un cambio hecho en el ERP no sobrevive al reinicio. El
servidor sigue escuchando solo en `127.0.0.1`; no uses este modo fuera de un
equipo aislado.

Comprueba el stack sin escribir datos:

```powershell
./scripts/verify-soa.ps1
```

Los registros están en `.local-runtime/`. No contiene información que deba publicarse.

La guía del flujo integrado, pruebas y pendientes está en [docs/ENTREGA-20261007.md](docs/ENTREGA-20261007.md).
El ERP es de uso local: no debe exponerse públicamente sin autenticación, permisos y HTTPS.

Estructura histórica del monorepo y despliegue Docker legacy (no equivale al nuevo arranque SOA local):

- **CRM / Trazabilidad** (`Backend-Trazabilidad/`) — app Go (server-render), puerto **5000**, base `CRM_Ascencio`. Maneja productos, fichas técnicas, pedidos, lotes, etc. Desde aquí se **publican prendas** en la tienda.
- **Ecommerce** (`Backend-Ascencio/`) — API Go del catálogo, puerto **8080**, base `ascencio` (usa PostgreSQL vía pgx). Serve el catálogo (`/api/v1/products`) y los assets (`/assets/`). Es el **receptor del puente** de publicación.
- **Frontend** (`Frontend/`) — Next.js (next-intl), puerto **3000**, con `output: 'standalone'`. Consume el backend por `BACKEND_INTERNAL_URL`.
- **Base de datos** — un único contenedor PostgreSQL que crea **2 bases**: `CRM_Ascencio` y `ascencio` (init en `database/init/`).

## Puente "Publicar prenda" (CRM → tienda)

Flujo: ficha primero, publicar después.

1. En el CRM se registra la prenda con su ficha técnica (composición, dimensiones, peso, color, etc.).
2. En la ficha del producto hay un botón **"Publicar en tienda"** (`/productos/{id}/publicar`) que abre un formulario con los datos de la ficha pre-rellenados + campos comerciales (precio, stock, categoría, países, visibilidad) **+ subida de foto**.
3. El CRM envía el formulario en `multipart/form-data` al ecommerce con la cabecera `X-Publish-Token` al endpoint:
   `POST /api/v1/admin/products` (ruta de Backend-Ascencio, `internal/handlers/publish.go`).
4. El ecommerce guarda la foto en `data/assets/uploads/` y hace un **upsert en `products`** (columna `image` → `/assets/...`), por lo que la prenda aparece de inmediato en el catálogo.
5. El CRM registra el resultado en la tabla ligera `producto_publicaciones` (slug en tienda, precio, estado), para evitar republistar/duplicar.

Seguridad del puente: solo responde cuando **PUBLISH_TOKEN** (ecommerce) coincide con **ELECTRONICA_PUBLISH_TOKEN** (CRM). Sin token configurado, la ruta responde 404.

## Estructura

```
D:\AscencioPeruProyecto
├── Backend-Ascencio/          # ecommerce Go API (:8080) y migraciones de su base
│   ├── cmd/api/main.go        # rutas, incl. POST /api/v1/admin/products
│   ├── internal/handlers/publish.go   # receptor del puente (multipart)
│   ├── internal/store/        # catálogo, pedidos y puente comercial
│   └── data/assets/           # imágenes (img, uploads…)
├── Backend-Trazabilidad/      # ERP Go: ESB (:5000) + servicios internos (5100–5107)
│   ├── main.go                # rutas, migraciones y arranque
│   ├── auth.go / usuarios.go  # sesión firmada, roles y gestión de accesos
│   ├── soa_runtime.go         # ESB, token interno y enrutado por servicio
│   └── templates/             # ERP server-rendered
├── Frontend/                  # Next.js (:3000)
├── database/init/             # dumps para crear las 2 DBs
│   ├── 01_cmr_ascencio.sql    # → CRM_Ascencio (ERP)
│   ├── 02_ascencio_schema.sql # → ascencio
│   └── 03_ascencio_seed.sql   # → ascencio (datos de ejemplo)
├── scripts/                   # start-local, start-soa, stop-local, verify-soa
├── docs/legacy/               # material histórico (no ejecutar)
├── deploy/                    # docker-compose, Dockerfiles, nginx, pg-init
└── .github/workflows/ci.yml   # vet + tests Go, typecheck + lint del frontend
```

## Despliegue en VPS (Docker Compose, ESB y orquestador)

El Compose de producción levanta portal, CRM, catálogo, inventario, compras, pedidos, pagos, personal, comercio, ESB y orquestador como procesos separados. El portal ejecuta las migraciones compartidas antes de que arranquen los dominios; el ESB queda publicado solo en `127.0.0.1:5000` para el proxy inverso del host. Los puertos internos `5100`–`5108` no se publican en Internet.

En la raíz del repositorio, configura `.env` con los valores reales. Conserva el `DB_PASS`, `SESSION_SECRET`, `PUBLISH_TOKEN` y credenciales existentes al actualizar el VPS. Genera `SOA_INTERNAL_TOKEN` con `openssl rand -hex 32`; no uses el valor de ejemplo.

```sh
docker compose --env-file .env -f deploy/docker-compose.yml config --quiet
docker compose --env-file .env -f deploy/docker-compose.yml up -d --build --remove-orphans
```

`--remove-orphans` reemplaza el contenedor monolítico anterior por los nuevos procesos, sin eliminar volúmenes. **No uses `docker compose down -v`**: eso borra las bases y los archivos cargados.

Verifica desde el VPS:

```sh
curl --fail http://127.0.0.1:5000/soa/health
curl --fail http://127.0.0.1:5000/soa/services
curl --fail http://127.0.0.1:5000/soa/services/orquestador
curl --fail http://127.0.0.1/es
```

La primera creación de PostgreSQL carga `database/init/*.sql`. En actualizaciones no se recrean bases existentes; el contenedor `portal` ejecuta las migraciones de la versión al iniciar.

Servicios expuestos:

| Puerto | Servicio |
|--------|----------|
| 80     | Frontend de la tienda (nginx) |
| 8080   | API + assets del comercio, enrutados por el ESB |
| 5000   | ESB ERP (solo loopback del VPS) |
| 5432   | PostgreSQL (opcional: comenta `ports` para no exponerlo) |

Los procesos internos `5100`–`5108` solo están expuestos en la red privada de Docker. El orquestador queda en el proceso `5108`; sus validaciones públicas se atienden por `http://127.0.0.1:5000/orquestacion/...` a través del ESB.

Si la tienda ya corre en otro proyecto Docker de la misma VPS (por ejemplo, el proxy Caddy actual), usa el overlay `deploy/docker-compose.vps-soa.yml`. Pon una copia privada de sus variables de ERP en un archivo fuera del repositorio y pásalo con `--env-file`; el overlay conecta los procesos al network existente `ascencio-web_default` y conserva el endpoint del ERP en `172.18.0.1:15081`.

Ejemplo con Nginx "real" como proxy inverso al 80/8080, más HTTPS (certbot) es lo recomendado en producción.

## Verificación manual del puente

Desde una shell (con `PUBLISH_TOKEN` configurado):

```sh
curl -s -X POST http://tuvps:8080/api/v1/admin/products \
  -H "X-Publish-Token: TU_TOKEN" \
  -F "slug=polo-pima-azul" \
  -F "name=Polo de pima azul" \
  -F "category=Polos" \
  -F "price=89.90" \
  -F "summary=Polo de algodón pima" \
  -F "stock=20" \
  -F "countries=PE,US" \
  -F "image=@foto.jpg"
```

Respuesta esperada:
```json
{"ok":true,"id":5,"slug":"polo-pima-azul","image":"/assets/uploads/polo-pima-azul.jpg","action":"created"}
```

## Desarrollo local (sin Docker)

El camino recomendado es `scripts/start-local.ps1`. Para levantar una pieza a mano:

- **ERP monolítico**: `PostgreSQL 18` con la base `CRM_Ascencio`; en `Backend-Trazabilidad`
  define `DATABASE_URL`, `SESSION_SECRET` (32+), `ERP_BIND_HOST=127.0.0.1` y
  `ERP_ADMIN_PASSWORD`, y ejecuta `go run .` (puerto 5000).
- **Ecommerce**: `go run ./cmd/api` en `Backend-Ascencio` (puerto 8080) con `.env`
  (ver `Backend-Ascencio/.env.example`).
- **Frontend**: `npm ci && npm run dev` en `Frontend` con `Frontend/.env`
  (ver `Frontend/.env.example`).

## Pruebas y CI

```powershell
# Backend (desde cada módulo)
go vet ./...
go test ./... -count=1

# Frontend
cd Frontend
npm run typecheck
npm run lint
```

Las pruebas del puente comercial se omiten si no defines `SHOP_COMMERCE_TEST_DSN` y
`ERP_COMMERCE_TEST_DSN`. Cuando las defines, crean esquemas desechables y no borran
datos de negocio. El flujo de CI (`.github/workflows/ci.yml`) ejecuta vet, tests,
typecheck y lint en cada push y pull request.

El esquema SQLite antiguo quedó archivado en [docs/legacy](docs/legacy/README.md):
la fuente de verdad es PostgreSQL y las migraciones en Go.
