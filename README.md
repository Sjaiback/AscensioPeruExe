# Ascencio Perú — Proyecto completo (monorepo)

## Desarrollo local (Windows)

El arranque local utiliza ahora servicios por proceso y un ESB HTTP en el puerto 5000.
Consulta el [informe de implementación SOA](docs/INFORME-SOA-IMPLEMENTACION.md), sus diagramas y límites.
El estado está en `http://localhost:5000/soa/health` y los contratos en `http://localhost:5000/soa/openapi.json`.
La separación es transicional: se conserva la base ERP compartida y el puente SQL comercial.
El despliegue Docker descrito más abajo sigue siendo el modo monolítico anterior; aún no despliega estos procesos SOA.

Desde PowerShell en esta carpeta ejecuta `./scripts/start-local.ps1`.
Para recompilar los servidores y recargar cambios: `./scripts/start-local.ps1 -Restart`.
Necesita PostgreSQL activo, Go, Node.js, las dependencias del frontend instaladas y los archivos privados `.env` configurados.
Abre la web en `http://localhost:3000/es` y el ERP en `http://localhost:5000`.
Los archivos temporales de Go son servidores locales; no se instala una aplicación de escritorio.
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
├── Backend-Ascencio/          # ecommerce Go API (:8080)
│   ├── cmd/api/main.go        # rutas, incl. POST /api/v1/admin/products
│   ├── internal/handlers/publish.go   # receptor del puente (multipart)
│   ├── internal/store/publish.go      # UpsertPublishedProduct
│   └── data/assets/           # imágenes (img, uploads…)
├── Backend-Trazabilidad/      # CRM Go (:5000)
│   ├── main.go                # rutas, incl. productos/{id}/publicar
│   ├── handlers_publicar.go   # form + envío multipart al ecommerce
│   └── templates/producto_publicar.html
├── Frontend/                  # Next.js (:3000)
├── database/init/             # dumps para crear las 2 DBs
│   ├── 01_cmr_ascencio.sql    # → CRM_Ascencio (schema + datos)
│   ├── 02_ascencio_schema.sql # → ascencio
│   └── 03_ascencio_seed.sql   # → ascencio (datos de ejemplo)
└── deploy/                    # docker-compose, Dockerfiles, nginx, pg-init
```

## Despliegue en VPS (Docker Compose)

Requisitos: Docker + Docker Compose v2 (con `--build`? no, `docker compose up`), y DNS hacia la VPS.

1. Sube la carpeta `D:\AscencioPeruProyecto` al servidor (scp, rsync, Git…).
2. Crea el `.env`:
   ```sh
   cp .env.example .env
   nano .env   # pon DB_PASS, SESSION_SECRET y PUBLISH_TOKEN reales
   ```
3. Arranca:
   ```sh
   cd deploy
   docker compose up -d --build
   ```
4. La primera vez Postgres crea las 2 bases y carga los `database/init/*.sql` (tardará un poco).

Servicios expuestos:

| Puerto | Servicio |
|--------|----------|
| 80     | Frontend de la tienda (nginx) |
| 8080   | API + assets del ecommerce (nginx) |
| 5000   | CRM / Trazabilidad |
| 5432   | PostgreSQL (opcional: comenta `ports` para no exponerlo) |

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

- **CRM**: `PostgreSQL 18` corriendo con bases `CRM_Ascencio` y `ascencio`; luego
  `go run .` en `Backend-Trazabilidad` (puerto 5000) — rellena `DATABASE_URL` si no usas el default.
- **Ecommerce**: `go run ./cmd/api` en `Backend-Ascencio` (puerto 8080) con `.env` (ver `Backend-Ascencio/.env.example`).
- **Frontend**: `npm ci && npm run dev` en `Frontend` con `Frontend/.env` (ver `Frontend/.env.example`).
