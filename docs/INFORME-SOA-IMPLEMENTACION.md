# Diseño de inventario de servicios y arquitectura SOA

Ascencio Perú · 20 de noviembre de 2026

## Resumen y alcance real

Se implementó una **separación operativa por procesos** del ERP/CRM, con siete servicios de dominio, un portal, un ESB HTTP local y un proceso dedicado de orquestación. El registro del ESB descubre los destinos configurados y consulta su salud. Se conservaron las pantallas y las operaciones existentes. El ESB y el orquestador no poseen conexión a la base de datos.

**La migración no está terminada:** los servicios de negocio comparten todavía el esquema PostgreSQL `CRM_Ascencio` y el núcleo de código Go. Persisten joins, claves foráneas y transacciones entre dominios. El comercio mantiene su puente SQL entre las dos bases. No debe describirse esta entrega como servicios con persistencia autónoma, separación completa del CRM o ESB con mensajería durable.

Se eligió la separación incremental para conservar consistencia de compras, recepciones, stock, reservas y comprobantes, sin copiar ni borrar datos reales. Las nuevas consultas JSON devuelven errores explícitos cuando falla una consulta, no una lista vacía engañosa.

## 1. Inventario detallado de servicios desarrollados

Todos los procesos internos escuchan solamente en loopback. El operador utiliza `http://localhost:5000`; no necesita navegar directamente a los puertos internos. El servicio asignado se puede comprobar mediante `X-SOA-Service` en la respuesta.

| Servicio / proceso | Puerto | Funcionalidades e interfaces conservadas | Contrato JSON nuevo | Dependencias actuales |
| --- | --- | --- | --- | --- |
| CRM | 5101 | Clientes B2C/B2B, contactos, direcciones y fechas. GET/POST `/clientes/*` | GET `/api/soa/v1/crm/clientes` | Tablas de identidad/clientes; pedidos consultan clientes. Sincronización web aún SQL |
| Catálogo técnico | 5102 | Productos, categorías, colecciones, composición y publicación. GET/POST `/productos/*`; JS de composición | GET `/api/soa/v1/catalogo/productos` | Hilos y materias primas, opciones del ERP; publica por ESB hacia comercio |
| Inventario y trazabilidad | 5103 | Existencias por ubicación, lotes, movimientos, salida de hilos, relaciones de origen. `/inventario/*`, `/lotes/*` | GET `/api/soa/v1/inventario/existencias`; GET `/api/soa/v1/inventario/trazabilidad/{id}` | Compras recibidas, hilos, proveedores, productos, responsables y reservas |
| Compras y proveedores | 5104 | Proveedores, artículos, cantidades, unidades, precios, hilos por proveedor y recepción. GET/POST `/compras/*`, `/proveedores/*` | GET `/api/soa/v1/compras/compras` | Proveedores e hilos; recepción escribe movimientos de inventario en transacción legacy compartida |
| Pedidos | 5105 | Pedidos manuales/web, detalle, estado, reservas, despachos y consulta de pagos. GET/POST `/pedidos/*` | GET `/api/soa/v1/pedidos/pedidos` | Clientes, catálogo, reservas, trabajadores, pagos; seguimiento web por puente SQL |
| Pagos y comprobantes | 5106 | Comprobantes, aplicación a pedidos/compras, conciliación y saldos. GET/POST `/pagos/*` | GET `/api/soa/v1/pagos/comprobantes` | Clientes/proveedores, pedidos/compras, monedas y responsables. No sustituye una pasarela ni emite ante SUNAT |
| Personal | 5107 | Trabajadores, cargos, áreas, roles, responsabilidades, permisos e incidentes. GET/POST `/trabajadores/*`, `/roles/*`, `/incidentes/*` | GET `/api/soa/v1/personal/trabajadores` | Estructura organizativa; otros módulos referencian responsables. La API nueva no expone sueldos |
| Portal/reportes ERP | 5100 | Dashboard existente en `/`; inicia migraciones del esquema antes de levantar los demás servicios | GET `/internal/health` autenticado | Lecturas agregadas del esquema compartido. La composición de reportes todavía usa SQL, no agregación de APIs |
| Comercio Go | 8080 | Catálogo público, identidad, carrito, checkout, cotizaciones y reclamaciones; publicación protegida | API existente `/api/v1/*`, rutas OAuth y auxiliares | Base comercial `ascencio`, proveedores externos y puente CRM SQL. Aún no separado en servicios comerciales individuales |
| Orquestador de negocio | 5108 | Composición de verificaciones de venta y preparación de producción; no escribe en tablas ni reemplaza las operaciones de Pedidos | POST `/orquestacion/pedidos/validar`; POST `/orquestacion/produccion/verificar` | Consulta CRM, Catálogo, Pedidos e Inventario por contratos REST privados a través del ESB; no conecta a PostgreSQL |
| ESB HTTP ligero | 5000 | Registro estático configurable por destino, descubrimiento y health probes, enrutamiento por dominio, mediación de token interno, correlación, timeouts y errores de transporte | GET `/soa/services`, `/soa/services/{name}`, `/soa/health`, `/soa/openapi.json` | Endpoints de servicios; no conecta a PostgreSQL. No hay cola ni persistencia de mensajes |
| Tienda Next.js | 3000 | Interfaz pública y proxy de API; en modo SOA las llamadas se dirigen al ESB | HTML y rutas proxy existentes `/backend-api/*`, `/backend-pages/*`, `/backend-assets/*`, `/backend-integrations/*` | ESB → comercio. No se rediseñaron pantallas |

Los siete dominios son instancias del mismo ejecutable con `SOA_SERVICE` diferente. El orquestador es un proceso separado que no abre conexión a la base de datos. La frontera HTTP impide que una instancia atienda rutas de otro dominio, aunque los dominios de negocio comparten código compilado. Esto permite detener/reiniciar un dominio independientemente; **no** permite todavía cambiar su modelo de datos sin coordinar consumidores.

### Descubrimiento y composición implementados

El ESB actúa como registro estático de destinos: usa `SOA_URL_<SERVICIO>` cuando está configurado y, de lo contrario, el puerto local asignado. `GET /soa/services` lista endpoint, protocolo, rutas y salud; `GET /soa/services/{name}` permite descubrir uno. `/soa/health` conserva la comprobación global. Esto es descubrimiento por configuración con health probes, no registro automático tipo Consul ni balanceador.

El proceso `orquestador` atiende el flujo y consume APIs internas por el mismo ESB; no accede a SQL:

| Proceso de negocio | Secuencia coordinada | Resultado |
| --- | --- | --- |
| Validar venta antes de confirmar | CRM verifica cliente → Catálogo verifica cada producto → Inventario consulta unidades terminadas disponibles | `LISTO` u `OBSERVADO`, con el detalle por prenda. Es de solo lectura; no crea el pedido ni reserva stock |
| Verificar materiales antes de producir | Pedidos consulta estado y líneas → Catálogo devuelve receta y merma en gramos → Inventario calcula gramos disponibles por hilo | `LISTO` u `OBSERVADO`, con gramos requeridos y disponibles. Es de solo lectura; no cambia el pedido ni consume hilo |

Contratos de referencia agregados: `/api/soa/v1/inventario/referencias/stock-productos`, `/api/soa/v1/inventario/referencias/stock-hilos` y `/api/soa/v1/pedidos/referencias/pedido-detalle`. El registro de consumidores autoriza al orquestador solo a estas lecturas y a las referencias CRM/catálogo necesarias.

La orquestación de acciones con efectos —por ejemplo crear pedido, reservar stock, registrar pago o cancelar y compensar— sigue requiriendo comandos idempotentes y una saga durable. No se marca esa atomicidad como implementada.

## 2. Arquitectura SOA preliminar

### Diagrama de lo implementado

Las flechas continuas indican tráfico HTTP. Las punteadas muestran el acoplamiento de datos que queda por eliminar.

```mermaid
flowchart TB
    U[Operador ERP] --> E[ESB HTTP local :5000]
    C[Cliente] --> W[Tienda Next.js :3000]
    W --> E
    E --> CR[CRM :5101]
    E --> CA[Catálogo técnico :5102]
    E --> IN[Inventario y trazabilidad :5103]
    E --> CO[Compras y proveedores :5104]
    E --> PE[Pedidos :5105]
    E --> PA[Pagos :5106]
    E --> RH[Personal :5107]
    E --> OR[Orquestador :5108]
    E --> P[Portal y migraciones :5100]
    E --> WEB[Comercio Go :8080]
    CA -->|Publicación HTTP vía ESB| E
    OR -->|Consultas de negocio REST/JSON| E
    CR -. SQL .-> DB[(CRM_Ascencio compartida)]
    CA -. SQL .-> DB
    IN -. SQL .-> DB
    CO -. SQL .-> DB
    PE -. SQL .-> DB
    PA -. SQL .-> DB
    RH -. SQL .-> DB
    P -. SQL .-> DB
    WEB -. Puente legacy SQL .-> DB
    WEB -. SQL .-> CW[(ascencio comercial)]
```

### Patrones utilizados

- **Strangler / migración incremental:** se conserva el comportamiento legacy mientras se extraen límites de ejecución y contratos.
- **Servicios por capacidad de negocio:** CRM, catálogo, inventario, abastecimiento, pedidos, pagos y personal. No se crea un servicio por tabla.
- **Fachada de integración / ESB HTTP ligero:** ruta → servicio, transporte request/reply, credencial M2M interna, correlación y errores homogéneos de transporte.
- **Adaptador legacy:** las pantallas y comandos actuales siguen siendo GET/POST HTML; las nuevas lecturas son JSON reutilizable.
- **Transacción local:** recepción/movimientos y aplicaciones siguen utilizando la transacción compartida existente. No se simula una saga que no existe.
- **Outbox y reintentos ya existentes en comercio:** continúan en el puente SQL; no se transformaron en un bus de eventos.

### Granularidad

Inventario es dueño lógico de stock, movimientos, reservas y trazabilidad; Compras agrupa proveedores, compra y recepción; Pedidos gestiona el ciclo de venta; Pagos administra aplicaciones y saldos; CRM administra identidad comercial. Portal es una interfaz/reportes, no un dominio propietario de todos los datos.

Estos límites están implementados a nivel HTTP/proceso. La propiedad física de tablas y las llamadas entre dominios aún deben migrarse; actualmente un handler de Pedidos puede leer tablas de CRM y de Pagos dentro de la base compartida.

### Arquitectura objetivo pendiente

```mermaid
flowchart LR
    UI[Web y portal ERP] --> ESB[Gateway y ESB]
    ESB --> CRM[CRM]
    ESB --> CAT[Catálogo]
    ESB --> INV[Inventario]
    ESB --> COM[Compras]
    ESB --> PED[Pedidos]
    ESB --> PAG[Pagos]
    ESB --> RH[Personal]
    CRM --> D1[(Datos CRM)]
    CAT --> D2[(Datos catálogo)]
    INV --> D3[(Datos inventario)]
    COM --> D4[(Datos compras)]
    PED --> D5[(Datos pedidos)]
    PAG --> D6[(Datos pagos)]
    RH --> D7[(Datos personal)]
    COM -. Recepción confirmada .-> BUS[Eventos durables con outbox]
    PED -. Reserva solicitada .-> BUS
    PAG -. Pago aplicado .-> BUS
    BUS -. Consumidor idempotente .-> INV
    BUS -. Progreso .-> PED
```

## 3. Contratos de servicio y estándares

### Contratos implementados

Archivo base: [`soa-openapi.json`](../Backend-Trazabilidad/contracts/soa-openapi.json). Disponible localmente en `/soa/openapi.json`. El documento OpenAPI 3.1 se amplía al servirlo con las referencias privadas, el descubrimiento del ESB y los dos flujos del orquestador. Los esquemas de algunos DTO de consulta siguen siendo preliminares; los comandos de negocio con efectos aún deben formalizarse.

| Recurso JSON | Campos de cada fila |
| --- | --- |
| CRM/clientes | `codigo_cliente`, `nombre_cliente`, `perfil_cliente` |
| Catálogo/productos | `codigo_producto`, `nombre_comercial`, `categoria_codigo`, `estado`, `unidad_inventario`, `sku_interno` |
| Inventario/existencias | `codigo_lote`, `codigo_ubicacion`, `stock_actual`, `unidad` |
| Compras/compras | `codigo_compra`, `codigo_proveedor`, `fecha_compra`, `moneda_codigo`, `estado` |
| Pedidos/pedidos | `codigo_pedido`, `codigo_cliente`, `fecha_hora_recepcion`, `moneda_codigo`, `estado` |
| Pagos/comprobantes | `codigo_pago`, `tipo_documento`, `estado`, `monto_total`, `moneda_codigo` |
| Personal/trabajadores | `codigo_trabajador`, `nombres`, `apellidos`, `estado_actual` |

Contrato de listado: `{"data":[],"limit":100,"offset":0}`. `limit` de 1 a 200; `offset` de 0 a 1 000 000. Orden estable por código. No se devuelve total. Un error de consulta devuelve 503; no se interpreta como ausencia de datos.

Trazabilidad por código: `{"data":{"inventario":{},"origenes":[],"movimientos":[],"existencias":[],"reservas":[]},"history_limit":200}`. Devuelve orígenes directos, no un árbol recursivo completo. Movimientos y reservas limitados a 200; para historial mayor se requiere ampliar el contrato con paginación. Identificador inexistente devuelve 404.

### Comunicación vigente

- HTTP local; REST/JSON UTF-8 para lecturas y API comercial.
- GET/POST y formularios HTML para los comandos ERP conservados; multipart para publicación de fotografías. No se deben etiquetar esos comandos como REST JSON.
- ESB sin traducción SOAP: no hay dependencia que exija SOAP/WSDL.
- Token `X-SOA-Token` entre ESB y procesos internos. Generación aleatoria y almacenamiento privado bajo `.local-runtime/soa`; no se entrega al navegador ni se propaga a comercio. Las rutas de otro dominio responden 404; sin token interno responden 401.
- Comercio conserva sus propias sesiones/CORS y `X-Publish-Token`. La protección de origen de formularios ERP se conserva al atravesar el ESB.
- `X-Request-ID` aleatorio generado por ESB; timeout de solicitud 40 s y timeout de cabeceras de respuesta 35 s. No hay reintento automático de comandos, para evitar duplicar operaciones legacy.
- Caída de un proceso → 503 `service_unavailable` con servicio y correlación. `/soa/health` comprueba servicios en paralelo y devuelve 503 si uno no responde.
- Consultas SQL internas aún presentes. No se afirma que todas las comunicaciones interdominio pasen ya por ESB.

### Contratos de comandos pendientes para autonomía

| Contrato objetivo | Datos mínimos | Garantía requerida |
| --- | --- | --- |
| Crear/actualizar cliente | Identidad comercial, contactos, versión | Deduplicación y control de concurrencia |
| Confirmar recepción | Compra/línea, material, cantidad/unidad, ubicación, lote proveedor, clave idempotente | Entrada de inventario una sola vez |
| Reservar/liberar inventario | Pedido/línea, producto, cantidad/unidad, clave idempotente | Sin sobreventa; compensación y liberación repetible |
| Aplicar pago | Comprobante, pedido/compra, moneda, monto, referencia, clave idempotente | No superar saldo disponible; auditar reversión |
| Registrar transformación | Inventario de origen/destino, cantidades y unidades | Conservar genealogía y consumos consistentes |

En la versión objetivo: HTTPS, autenticación de operador/RBAC, secretos rotables, eventos versionados y entrega al menos una vez con deduplicación. Importes decimales exactos con moneda y cantidades con unidad; no introducir operaciones financieras basadas en redondeos binarios. No hay auditoría central completa ni broker durable en esta entrega.

## 4. Operación local

Desde la raíz del proyecto:

```powershell
./scripts/start-soa.ps1
# Recompilar y sustituir los procesos locales propiedad del proyecto:
./scripts/start-soa.ps1 -Restart
# Comprobación de servicios, contratos y ruta web sin insertar datos:
./scripts/verify-soa.ps1
```

`start-local.ps1` utiliza ahora este modo por defecto. `start-local.ps1 -Monolith -Restart` conserva el arranque legacy como alternativa de desarrollo; no borra datos ni detiene automáticamente todos los procesos internos SOA. No ejecutar ambos modos simultáneamente.

El arranque compila el código, ejecuta pruebas ERP, inicia primero el portal/migraciones, espera disponibilidad de cada dominio y finalmente inicia ESB y web. Conserva la configuración privada existente. Si hay un programa ajeno ocupando un puerto reservado, no lo cierra. Los fallos dejan registros en `.local-runtime/soa` y pueden dejar procesos parciales para diagnóstico; usar `-Restart` tras corregir la causa.

- ERP/ESB: `http://localhost:5000`.
- Web: `http://localhost:3000/es`.
- Salud: `http://localhost:5000/soa/health`.
- Descubrimiento y estado: `http://localhost:5000/soa/services` o `http://localhost:5000/soa/services/crm`.
- Contrato: `http://localhost:5000/soa/openapi.json`.
- Ejemplo: `http://localhost:5000/api/soa/v1/inventario/trazabilidad/DEMO-LOT-PT-001`.
- Validar cliente, producto y stock antes de una venta (sesión ERP requerida):

```powershell
Invoke-RestMethod 'http://localhost:5000/orquestacion/pedidos/validar' -Method Post -WebSession $session -ContentType 'application/json' -Body '{"codigo_cliente":"CLI-001","items":[{"codigo_producto":"PON-001","cantidad":1}]}'
```

- Revisar un pedido confirmado contra su receta y stock de hilos:

```powershell
Invoke-RestMethod 'http://localhost:5000/orquestacion/produccion/verificar' -Method Post -WebSession $session -ContentType 'application/json' -Body '{"codigo_pedido":"PED-001"}'
```

Ambas respuestas incluyen `process`, `status`, los dominios consultados y el `request_id` correlacionable en el log del ESB. Son validaciones de solo lectura.

**Seguridad:** el ERP sigue siendo solo local; los procesos internos usan loopback y token. El token de servicio no sustituye login/RBAC del operador. No abrir puertos a Internet. Comercio mantiene su configuración de escucha anterior; requiere revisión de red antes de cualquier despliegue.

## 5. Verificación y próximos hitos

Pruebas automatizadas añadidas: asignación de rutas a dominios; rechazo de rutas ajenas y token incorrecto; preservación de método/query/redirección; correlación; no filtración de token a comercio; respuesta 503 ante proceso caído; descubrimiento de servicios; cobertura de contratos OpenAPI; bloqueo de destinos externos; formularios con origen válido y rechazo de origen externo; delegación de autenticación comercial. Pruebas de integración del orquestador recorren el enrutamiento HTTP del ESB y simulan las fronteras de CRM, Catálogo, Pedidos e Inventario; no insertan pedidos ni alteran inventario.

Pruebas locales de lectura anteriores: salud de nueve destinos, siete listados JSON, trazabilidad DEMO y pantallas ERP. Se comprobó el proxy de la tienda a través del ESB; paginación inválida devuelve 400, inventario inexistente 404, acceso directo al CRM sin token 401 y publicación comercial sin credencial 401. No se generaron nuevas compras, pagos ni recepciones reales para verificar esta migración.

El stock comercial ya tiene un recorrido entre Tienda y ERP: el checkout descuenta unidades dentro de su transacción; el puente durable importa el pedido y registra la reserva en `stock_productos`; cancelar libera la reserva y despachar la cierra sin descontarla dos veces. Las escrituras son idempotentes por pedido e ítem. El catálogo marca entre una y tres unidades como «Últimas unidades». El detalle operativo y la demostración están en [`docs/FLUJO-STOCK-COMERCIAL.md`](FLUJO-STOCK-COMERCIAL.md). La prueba de integración con bases aisladas requiere los DSN de prueba y no se ejecutó en este entorno.

Las pruebas de ESB, descubrimiento, orquestación y páginas ERP pasan con `go test ./...`; la compilación de ambos servicios también pasa. El build de producción de Next.js pasa. La prueba del puente de compra contra bases aisladas queda condicionada a configurar los DSN de prueba; no se conectó ni alteró una base de producción durante esta verificación. La comprobación `-race` no se ejecutó.

Hitos pendientes, en orden:

1. Formalizar esquemas DTO completos y comandos idempotentes de Inventario; pruebas contractuales de concurrencia, recepción, reserva y cancelación.
2. Sustituir escrituras interdominio en Compras/Pedidos por esos contratos y compensaciones verificadas.
3. Extraer CRM y sustituir el puente SQL comercial por API/eventos, conservando identidad única y reintentos.
4. Separar esquemas/credenciales y después bases por propietario, migrar claves foráneas entre dominios a referencias verificadas por contrato.
5. Agregar outbox/broker durable, auditoría central, autenticación/RBAC, observabilidad y despliegue HTTPS.

### Relación con las indicaciones solicitadas

| Indicación | Entrega |
| --- | --- |
| Inventario con funciones, interfaces y dependencias | Sección 1 |
| Arquitectura preliminar, patrones, granularidad y contratos | Secciones 2 y 3; distinguir transición implementada y objetivo pendiente |
| Estándares de comunicación | Sección 3 y OpenAPI versionado |
| Diagrama SOA propuesto | Diagramas Mermaid de transición y objetivo en sección 2 |

La documentación cubre los cuatro apartados. El software queda en transición SOA por procesos; la autonomía de datos y la comunicación exclusivamente por servicios todavía no están completadas.
