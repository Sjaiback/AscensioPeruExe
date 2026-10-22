# Inventario de servicios y arquitectura SOA preliminar

> Documento histórico del 12/10. Para la separación por procesos implementada posteriormente, consultar [INFORME-SOA-IMPLEMENTACION.md](INFORME-SOA-IMPLEMENTACION.md). La autonomía de datos sigue pendiente.

Evaluación del código al 12 de octubre de 2026. Este documento distingue componentes implementados, módulos internos y servicios propuestos. No certifica preparación para producción.

## 1. Inventario de funcionalidades e interfaces implementadas

| Componente / capacidad | Funcionalidad | Interfaz | Dependencias y relaciones |
| --- | --- | --- | --- |
| Tienda Next.js | Catálogo, carrito, checkout, cuenta, historia y presentación multilingüe | HTML al navegador; llamadas HTTP a API | API comercial; no constituye por sí sola un servicio de dominio |
| Catálogo comercial (API Go) | Consulta de prendas y publicación desde ERP | `GET /api/v1/products`, `GET /api/v1/products/{slug}`; `POST /api/v1/admin/products`, `DELETE /api/v1/admin/products/{slug}` | Base comercial `ascencio`; publicación recibida desde ERP con token M2M |
| Identidad y clientes (API Go) | Registro, login, sesión, recuperación y acceso social | `/api/v1/auth/*`, `GET /api/v1/session`; callbacks de proveedores | Base comercial, proveedores OAuth y correo; sincroniza clientes con CRM |
| Carrito y pedidos web (API Go) | Carrito, checkout, confirmación y control de stock comercial | `POST /api/v1/cart`, `POST /api/v1/checkout`, `GET /api/v1/order-confirmation` | Catálogo, identidad, base comercial; puente importa pedidos al ERP |
| Cotizaciones y reclamaciones (API Go) | Solicitudes de exportación y reclamaciones | `POST /api/v1/export-quote`, `POST /api/v1/claims`, `GET /api/v1/claim-confirmation` | Base comercial y correo según configuración |
| Clientes y proveedores (módulos ERP Go) | Fichas, contactos, direcciones, proveedores y clasificación | Formularios HTML GET/POST en `/clientes` y `/proveedores` | Base `CRM_Ascencio`; compras y pedidos |
| Productos y composición (módulo ERP) | Fichas técnicas, categorías, colecciones y mezclas de hilos | Formularios `/productos`; publicación multipart a API comercial | Materias primas, catálogo de hilos, ERP DB y API comercial |
| Compras y recepción (módulo ERP) | Artículos, cantidades, unidades, precios; recepción de hilos | `/compras`, `/compras/{id}/materias`, POST `/compras/{id}/recibir/{item}` | Proveedores, hilos, ubicaciones y movimientos de inventario |
| Inventario y trazabilidad (módulo ERP) | Existencias, lotes, entradas/salidas, origen y consumo de materia prima | `/inventario`, `/lotes`, POST `/inventario/lotes/{id}/salida` | Compras, productos, proveedores, trabajadores; vistas y relaciones SQL |
| Pedidos y pagos (módulos ERP) | Pedidos manuales/web, reservas, despachos y aplicación de comprobantes | `/pedidos`, `/pagos`, POST `/pedidos/{id}/estado-web` | Clientes, productos, inventario, trabajadores y base ERP; puente devuelve progreso a web |
| Personal y organización (módulos ERP) | Trabajadores, sueldo acordado, permisos, cargos, áreas, roles y responsabilidades | `/trabajadores`, `/roles`, `/trabajadores/{id}/permisos/nuevo` | Base ERP; responsables de operaciones |
| Puente comercial (trabajador interno API) | Clientes, catálogo, pedidos, pagos reconocidos, estados y seguimiento | SQL PostgreSQL contra ambas bases; ejecución periódica, no endpoint independiente | API Go en ejecución; ambas bases disponibles; outbox y reintentos |

Los módulos ERP y las capacidades API no son procesos autónomos por separado: se despliegan principalmente como dos aplicaciones Go. Los formularios ERP no son contratos REST JSON reutilizables.

### Evidencias en el repositorio

- Rutas API: `Backend-Ascencio/cmd/api/main.go`.
- Rutas ERP: `Backend-Trazabilidad/main.go`.
- Publicación y token: `Backend-Ascencio/internal/handlers/publish.go`.
- Clientes/outbox: `Backend-Ascencio/internal/store/crm_sync.go`.
- Puente de pedidos y estados: `Backend-Ascencio/internal/store/commerce_sync.go`.
- Compras: `Backend-Trazabilidad/compras_articulos.go`; recepción en los handlers de inventario de hilos.
- Origen y existencias: `Backend-Trazabilidad/handlers_lotes.go`, `schema.sql`.

## 2. Arquitectura actual

```mermaid
flowchart LR
    C[Cliente] --> W[Tienda Next.js :3000]
    W -->|HTTP / JSON| A[API comercial Go :8080]
    O[Operador] -->|HTTP / HTML y formularios| E[ERP y CRM Go :5000]
    E -->|HTTP multipart / token| A
    A --> D1[(PostgreSQL ascencio)]
    E --> D2[(PostgreSQL CRM_Ascencio)]
    A --- B[Puente interno con outbox y reintentos]
    B -->|SQL| D1
    B -->|SQL| D2
```

Patrones existentes: capas handlers/store en API; separación de presentación y persistencia; publicación con credencial máquina a máquina; outbox de sincronización; reintentos y consistencia eventual; transacciones locales y bloqueo de sincronización. No hay transacción distribuida entre bases. El inventario físico y el stock comercial son conceptos distintos: no debe suponerse equivalencia automática de todos sus movimientos.

## 3. SOA preliminar propuesta (no implementada)

Granularidad: servicios por capacidad de negocio, no uno por tabla ni por campo. Compras/recepción pertenecen a abastecimiento; existencias/reservas/origen a inventario; pedidos orquesta la venta; pagos conserva su responsabilidad financiera. El portal ERP es consumidor, no propietario universal de las bases.

```mermaid
flowchart TB
    W[Tienda] --> G[API Gateway / fachada]
    E[Portal ERP y CRM] --> G
    G --> I[Identidad y clientes]
    G --> C[Catálogo]
    G --> P[Pedidos]
    G --> V[Inventario y trazabilidad]
    G --> A[Abastecimiento]
    G --> F[Pagos y comprobantes]
    G --> R[Personal]
    P -->|Solicitar / liberar reserva| V
    P -->|Consultar pago aplicado| F
    A -->|Recepción confirmada| V
    C -->|Referencia de producto| P
    I -->|Referencia de cliente| P
    A -.-> B[Eventos / outbox]
    V -.-> B
    P -.-> B
    F -.-> B
    B -.-> T[Proyección comercial y seguimiento]
```

Cada servicio sería propietario de sus datos y expondría contratos, sin escribir directamente en la base de otro. La separación puede comenzar dentro del monolito modular y evolucionar a procesos independientes; SOA no exige crear microservicios para cada CRUD.

Patrones propuestos: fachada/gateway; contratos versionados; servicios de negocio cohesivos; outbox transaccional y consumidores idempotentes; orquestación de reserva/pago/pedido con compensación, sin prometer atomicidad distribuida. Liberar una reserva es compensación; una devolución financiera requiere operación explícita y auditada.

## 4. Comunicación y contratos

### Lo existente

- HTTP y JSON para la API pública; rutas comerciales bajo `/api/v1`.
- `multipart/form-data` para publicar producto/foto; `X-Publish-Token` para esa integración.
- HTML y formularios GET/POST para ERP; SQL para el puente entre bases.
- No se encontró implementación SOAP/WSDL ni una especificación OpenAPI completa versionada.

### Estándar propuesto

- REST sobre HTTPS en despliegue, JSON UTF-8; HTTP localhost solo para desarrollo.
- OpenAPI 3.1 por servicio: campos requeridos, límites, enumeraciones, respuestas y autorización.
- Identificadores estables; fechas ISO 8601 con zona para instantes; moneda ISO 4217; importes decimales exactos y unidades explícitas.
- Errores uniformes, códigos HTTP y `correlation_id`; no mezclar ausencia de registros con errores de consulta.
- Idempotencia para operaciones de creación/recepción/pago; timeouts y reintentos limitados solo cuando sean seguros.
- Autorización por rol y credenciales M2M rotables; trazas y auditoría. El ERP actual necesita autenticación administrativa antes de exposición pública.
- Eventos con `event_id`, `event_type`, `version`, `occurred_at`, `aggregate_id`, `payload`; entrega al menos una vez y deduplicación por consumidor.

### Contratos mínimos que deben formalizarse

| Operación propuesta | Solicitud mínima | Respuesta / regla |
| --- | --- | --- |
| Reservar inventario | `order_id`, `product_id`, cantidad, unidad, clave idempotente | `reservation_id`, estado; rechazar existencias insuficientes; reintento no duplica |
| Confirmar recepción | `purchase_id`, línea, hilo/artículo, cantidad, unidad, ubicación, lote proveedor | Recepción y movimiento ligados; no aumentar inventario al crear la compra |
| Aplicar pago | `payment_id`, `order_id`, moneda, monto, referencia | Aplicación y saldo; validar moneda y evitar exceder saldo disponible |
| Consultar trazabilidad | `lot_id` o `order_id` | Orígenes, cantidades, proveedores, movimientos, reservas y despachos |
| Publicar producto | SKU, nombre, categoría, precio, moneda, disponibilidad y foto | Producto comercial y versión; autorización M2M |

Esta tabla es un diseño preliminar, no una afirmación de endpoints nuevos. El contrato ejecutable, esquemas JSON y pruebas de compatibilidad quedan pendientes.

## 5. Cumplimiento de las indicaciones

| Indicación | Evaluación |
| --- | --- |
| Inventario detallado con funciones, interfaces y dependencias | Documentado arriba para componentes actuales; debe mantenerse conforme evolucione el código |
| Arquitectura SOA preliminar, patrones, granularidad y contratos | Propuesta preliminar incluida; autonomía de servicios y contratos ejecutables todavía pendientes |
| Estándares de comunicación | Actual HTTP/JSON/multipart y SQL descrito; estándar REST/HTTPS y eventos propuesto. SOAP no es obligatorio |
| Diagrama de arquitectura SOA | Diagramas Mermaid actual y propuesto incluidos; visibles en GitHub |

Conclusión: el repositorio dispone ahora de una entrega documental preliminar que aborda los cuatro puntos. La implementación cumple parcialmente con SOA; no es todavía una arquitectura de servicios desacoplados ni una solución certificada para producción.

## Datos sintéticos

`Backend-Trazabilidad/cmd/seed-demo` carga datos identificados como DEMO mediante transacción e incluye reservas, despachos y vouchers ficticios sin valor tributario. Por defecto consulta conteos; requiere `-apply` y `ERP_DEMO_DSN` privado para insertar. Los datos de la BDD principal no se suben a GitHub: se versiona el generador, no un respaldo de clientes ni pagos.
