# Migración hacia servicios desacoplados

## Estado verificado

Extracciones implementadas: **las lecturas de referencias de Pedidos y CRM pasan por el ESB** y **Compras envía las recepciones a Inventario con outbox e inbox idempotente**. No es todavía una SOA totalmente desacoplada. Se mantienen la base ERP y sus claves foráneas compartidas, otras consultas entre dominios y el puente SQL de Comercio. El Word anterior describe la arquitectura previa a estas extracciones; no debe usarse para afirmar que la migración está concluida.

Pedidos conserva SQL sobre `pedidos`, `pedido_detalle`, `despachos` y `web_pedidos`. Su listado, formularios, detalle, validación de referencias al guardar y comprobaciones al eliminar ya no consultan directamente tablas de clientes, trabajadores, catálogo, reservas ni pagos. El modo monolítico explícito (`SOA_SERVICE` vacío) conserva compatibilidad; nunca se activa como fallback tras un fallo HTTP.

```mermaid
sequenceDiagram
    actor U as Operador
    participant E as ESB 5000
    participant P as Pedidos 5105
    participant C as CRM 5101
    U->>E: GET /pedidos/nuevo
    E->>P: Reenvío HTTP con token y correlación
    P->>E: GET /api/soa/v1/crm/referencias/clientes
    Note over P,E: X-SOA-Caller pedidos y credencial interna
    E->>C: Consulta al propietario CRM
    C-->>E: JSON data limit offset
    E-->>P: Respuesta de CRM
    P-->>E: Formulario HTML con clientes
    E-->>U: Página
```

## Contratos privados implementados

Prefijo: `/api/soa/v1/`. Método GET. Entrada autenticada por `X-SOA-Token` y `X-SOA-Caller`. Los permisos de consumo se comprueban por contrato: Pedidos consume clientes, catálogo, reservas y pagos; CRM consume países, monedas, personal, historial de pedidos y códigos de cliente; Compras consume ubicaciones. El token se conserva en configuración privada del servidor, nunca se añade al HTML. Es una credencial M2M compartida del entorno local, no una identidad criptográfica independiente por servicio ni un login de operador.

Respuesta: `{"data":[],"limit":200,"offset":0}`. `limit` entre 1 y 200, `offset` entre 0 y 99999. El consumidor recorre todas las páginas; un límite de seguridad o tiempo produce error, no resultados incompletos silenciosos. Identificadores de hasta 128 caracteres, parametrizados en SQL. Se rechazan parámetros desconocidos. No se permiten SQL, nombres de tabla ni columnas enviados por el consumidor.

| Propietario y recurso | Filtro | Campos devueltos |
| --- | --- | --- |
| `crm/referencias/clientes` | `codigo` opcional | codigo, nombre, perfil_cliente |
| `personal/referencias/trabajadores` | `codigo` opcional | codigo, nombre, estado_actual; sin sueldo ni correo |
| `catalogo/referencias/productos` | `codigo` opcional | codigo, nombre, unidad_inventario |
| `catalogo/referencias/monedas` | `codigo` opcional | codigo, nombre |
| `catalogo/referencias/unidades` | `codigo` opcional | codigo, nombre |
| `catalogo/referencias/paises` | `codigo` opcional | codigo, nombre |
| `catalogo/referencias/composicion` | `codigo` de producto opcional | codigo_producto, porcentaje, es_principal, materia_nombre, unidad_base |
| `inventario/referencias/reservas-pedido` | `pedido` obligatorio | codigo_reserva, item, codigo_lote, codigo_ubicacion, cantidad, estado, codigo_producto, ubicacion_nombre |
| `pagos/referencias/pagos-pedido` | `pedido` obligatorio | id_aplicacion, codigo_pago, monto_aplicado, fecha, conciliado_por, serie, numero, tipo_documento, comprobante_estado, moneda_codigo, monto_total, saldo |
| `pedidos/referencias/historial-cliente` | `cliente` obligatorio | codigo_pedido, fecha_pedido, estado, total; solo CRM |
| `catalogo/referencias/codigos-cliente` | `cliente` obligatorio | codigo_producto, codigo_cliente, codigo_externo_cliente; solo CRM |
| `inventario/referencias/ubicaciones` | `codigo` opcional | codigo, nombre; solo Compras |

La composición todavía combina las tablas existentes dentro de Catálogo: eliminar la dependencia de materias primas respecto de Inventario es otro trabajo pendiente. Clasificar un endpoint por propietario lógico no aísla por sí mismo sus tablas.

## Fallos y trazabilidad

- El consumidor usa únicamente `SOA_ESB_URL`, por defecto `http://127.0.0.1:5000`; no conoce el puerto de CRM ni su conexión de datos.
- Destino del cliente restringido a loopback en este despliegue local. No sigue redirecciones con credenciales. Timeout de 6 segundos por petición y 8 por lectura paginada, sin reintentos automáticos.
- El bus autentica las nuevas rutas de referencias antes de inyectar su token. El propietario comprueba el consumidor permitido. El navegador sin credencial obtiene 401.
- Cada llamada genera una correlación propia; el bus registra `request`, `parent`, `caller`, `target`, método y ruta, sin cuerpo, parámetros, datos personales ni credenciales.
- Las referencias se validan antes de abrir la transacción local de creación o edición. Una dependencia inaccesible produce HTTP 503 sin guardar el pedido.
- No se implementa una transacción distribuida: la validación previa no sustituye una saga ni impide por sí misma cambios concurrentes en otro dominio.

## Verificación

`go test ./...` y `go vet ./...` verifican compilación, enrutamiento, paginación, rechazo de respuestas inválidas, autenticación del consumo y ausencia de fallback SQL. `TestSOAOrderSaveStopsBeforeSQLOnDependencyFailure` utiliza una aplicación sin conexión de datos para comprobar que no intenta escribir si falla una referencia.

La prueba opcional `TestSOAOrdersWithoutForeignTables`, con `ERP_TEST_DSN`, crea un esquema temporal aleatorio que contiene únicamente las tablas propias de Pedidos, sin tablas de CRM, catálogo, personal, pagos ni stock. Comprueba listado, formulario, detalle, edición y creación usando dependencias HTTP simuladas detrás del ESB. Después elimina únicamente ese esquema de prueba. Esto acredita el desacoplamiento de esas lecturas, no el aislamiento de las credenciales productivas.

`TestSOACRMWithoutForeignTables` realiza la misma comprobación para listado, formularios y ficha de clientes sin tablas de Pedidos, Catálogo ni Personal. `TestSOACRMDeleteFailsClosed` verifica que una dependencia caída impide intentar la eliminación.

## Recepciones entre Compras e Inventario

En modo SOA, el formulario de recepción persiste un comando en `soa_compra_recepciones`, tabla propiedad de Compras. Solo después lo envía por ESB al contrato `POST /api/soa/v1/inventario/commands/recepciones`. Inventario guarda en una transacción propia el identificador y hash del comando en `soa_inventario_recepciones`, y crea lote y movimiento. Compras actualiza sus kg recibidos y su abastecimiento únicamente al recibir una confirmación válida.

El DTO contiene `command_id` hexadecimal de 32 caracteres, `codigo_compra`, `compra_item`, `codigo_hilo`, `codigo_proveedor`, `cantidad_kg` como cadena con tres decimales, `precio_kg` opcional en USD, `codigo_ubicacion`, `color` y `lote_proveedor`. Respuesta 200: `command_id` y `codigo_lote`. Repetir ID y contenido devuelve el mismo lote; cambiar el contenido con el mismo ID devuelve 409. Una ubicación inexistente devuelve 422 sin dejar una entrada incompleta en el inbox. El contrato exige el consumidor Compras y su credencial M2M; no acepta el envío directo del navegador ni SQL arbitrario.

Un worker de Compras intenta una entrega cada cinco segundos, con espera creciente hasta cinco minutos entre reintentos de un comando. Cada intento tiene timeout. Los estados son PENDIENTE, APLICADA y REVISION. Tras veinte intentos o un rechazo de validación/autorización, queda en REVISION y requiere intervención. La interfaz muestra las recepciones y sus incidencias; los kg pendientes o en revisión quedan descontados del saldo libre. No se permite reemplazar ni eliminar una compra con recepciones SOA. Una respuesta perdida no demuestra que Inventario no haya aplicado la entrada: por eso nunca se genera otro identificador automáticamente para esos kg.

Esto es entrega con reintentos e idempotencia local, no una garantía de entrega exactamente una vez en toda la red ni una transacción distribuida. Se conservan claves foráneas heredadas entre las tablas de ambos dominios; su eliminación y el corte a credenciales aisladas siguen pendientes. El proceso monolítico explícito conserva la recepción transaccional anterior.

La prueba `TestSOAReceiptLostAckDoesNotDuplicateStock` crea dos esquemas temporales: Compras sin tablas de stock e Inventario sin tablas de compras. Usa un Inventario HTTP real detrás del ESB, pierde deliberadamente la primera confirmación después del commit y reintenta. Comprueba un solo lote, movimiento, inbox y abastecimiento, los kg correctos, el rechazo de sobre-recepción pendiente y el conflicto de contenido. No utiliza ni modifica compras reales.

El OpenAPI servido en `/soa/openapi.json` incorpora automáticamente las rutas concretas del registro de referencias y el comando de recepción, además del contrato inicial; su versión es 1.1.0. Los esquemas detallados de las respuestas de lectura siguen siendo preliminares.

## Trabajo pendiente para aislamiento completo

1. Extraer las lecturas cruzadas de CRM, Catálogo, Inventario, Compras, Pagos y los reportes a contratos; mantener pruebas de propiedad de cada tabla.
2. Extender la recepción idempotente implementada a reserva, liberación y aplicación de pagos. Cada dominio necesita transacción y outbox propios, consumidores con inbox y compensaciones verificadas. Incorporar una interfaz supervisada para resolver las recepciones en REVISION sin alterar su identificador.
3. Sustituir las escrituras SQL del puente web por comandos de CRM y Pedidos a través del ESB, conservando identificadores externos y deduplicación.
4. Migrar datos con copia y conciliación; dar a cada servicio una base o esquema con credencial exclusiva sin acceso a datos ajenos. Eliminar claves foráneas entre dominios después del corte, no antes.
5. Separar arranque y migraciones por dominio, comprobar restauración y añadir autenticación administrativa y credenciales M2M por servicio antes de producción.

El arranque crea las tablas técnicas de outbox/inbox si no existen. Las pruebas trabajan con esquemas temporales y no mueven ni borran datos de negocio reales.
