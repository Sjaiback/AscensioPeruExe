# Dónde está el código de la arquitectura SOA

Ruta de presentación: `D:\PresentacionSOA`.
Los números de línea corresponden a esta versión del proyecto.

## Archivos que debes abrir

| Componente | Archivo y línea | Qué muestra |
| --- | --- | --- |
| Inicio de cada proceso | Backend-Trazabilidad/main.go:12 | main lee SOA_SERVICE y decide ejecutar ESB, orquestador o dominio |
| Puertos por servicio | Backend-Trazabilidad/soa_runtime.go:17 | Registro de nombres y puertos; CRM es 5101 |
| Selección del propietario | Backend-Trazabilidad/soa_runtime.go:82 | soaOwner: /clientes va a CRM, /pedidos a Pedidos, /inventario a Inventario |
| Dirección del servicio | Backend-Trazabilidad/soa_runtime.go:156 | soaTarget obtiene y valida la URL configurada del destino |
| Mediación del ESB | Backend-Trazabilidad/soa_runtime.go:192 | newSOABus construye los proxies y atiende descubrimiento, salud y peticiones |
| Selección del proxy | Backend-Trazabilidad/soa_runtime.go:327 | Busca el propietario de la ruta en el registro de proxies |
| Reenvío de petición | Backend-Trazabilidad/soa_runtime.go:337 | proxy.ServeHTTP reenvía hacia el servicio y devuelve su respuesta |
| Servidor ESB | Backend-Trazabilidad/soa_runtime.go:341 | runSOABus inicia el servidor HTTP del bus |
| Configuración del CRM | deploy/docker-compose.vps-soa.yml:47 | Proceso independiente con SOA_SERVICE=crm y puerto 5101 |
| Registro del ESB en VPS | deploy/docker-compose.vps-soa.yml:167 | SOA_URL_CRM=http://crm:5101 y destinos de los demás dominios |
| Listado de clientes | Backend-Trazabilidad/handlers_clientes.go:11 | hClientesList implementa la pantalla del CRM |
| Ficha del cliente | Backend-Trazabilidad/handlers_clientes.go:89 | hClienteDetail consulta contactos y direcciones y renderiza la ficha |
| Cliente HTTP de servicios | Backend-Trazabilidad/soa_client.go:95 | page construye GET al ESB, adjunta token e identidad y procesa JSON |
| Referencias del dominio | Backend-Trazabilidad/soa_client.go:160 | referenceRows utiliza el cliente HTTP en modo SOA |
| Pedidos solicita clientes | Backend-Trazabilidad/pedidos_references.go:13 | pedidoReferences solicita los contratos de referencia que necesita el formulario |
| Contratos del CRM | Backend-Trazabilidad/soa_references.go:90 | registerSOAReferenceEndpoints atiende las consultas de referencia del dominio |
| Orquestación de venta | Backend-Trazabilidad/orquestador.go:56 | validateSale consulta CRM, Catálogo e Inventario por ESB |
| Orquestación de producción | Backend-Trazabilidad/orquestador.go:118 | verifyProduction consulta Pedidos, Catálogo e Inventario por ESB |

## Recorrido al abrir Clientes

1. El operador abre https://erp.ascencioperu.com/clientes.
2. Caddy dirige el tráfico al proceso esb:5000.
3. soaOwner identifica que /clientes corresponde a crm.
4. El ESB usa el destino SOA_URL_CRM, configurado como http://crm:5101.
5. El proxy reenvía la petición al proceso CRM; hClientesList consulta sus datos.
6. La respuesta HTML regresa a través del ESB y Caddy al navegador.

## Recorrido cuando Pedidos necesita clientes

pedidoReferences solicita crm/referencias/clientes mediante referenceRows.
El método page construye una petición a la URL estable del ESB:

`GET /api/soa/v1/crm/referencias/clientes?limit=200&offset=0`

El ESB reconoce el dominio crm en la ruta y envía la petición a crm:5101.
La frontera del servicio verifica el token y el consumidor. CRM responde JSON;
Pedidos lo utiliza para poblar o validar sus referencias de clientes.
El consumidor conoce el contrato y el ESB; la dirección física del CRM está
centralizada en la configuración del bus.

## Qué significa ERP en este repositorio

Backend-Trazabilidad contiene el ERP y los dominios extraídos. No existe un
segundo proyecto completo de CRM: el mismo ejecutable Go se inicia con distintas
identidades SOA_SERVICE. En Docker cada identidad corre en su propio proceso.
Portal es 5100, CRM 5101, Catálogo 5102, Inventario 5103, Compras 5104,
Pedidos 5105, Pagos 5106, Personal 5107 y Orquestador 5108. ESB escucha en 5000.
Backend-Ascencio contiene el backend del ecommerce y Frontend la tienda Next.js.

La base del ERP todavía es compartida. La sincronización histórica del ecommerce
con el CRM usa un puente SQL en Backend-Ascencio/internal/store/crm_sync.go y
commerce_sync.go; no debe presentarse ese puente como una llamada por ESB.

## Direcciones de entrega en el CRM

La libreta del ecommerce se guarda en customer_addresses. Los cambios en esa
tabla ponen al cliente en crm_customer_outbox y el sincronizador los copia a
cliente_direcciones. web_origen identifica las filas procedentes de la web para
actualizarlas sin reemplazar direcciones manuales. La ficha muestra únicamente
las direcciones vigentes de la libreta y las direcciones manuales del ERP.
Las direcciones históricas de pedidos permanecen en el detalle de Pedidos y no
se incorporan a la libreta del cliente. Se conserva el mismo nombre, calle,
interior, distrito, ciudad, región, referencia y marca predeterminada de la web.

Archivos de esta integración: internal/store/crm_addresses.go, crm_sync.go y
commerce_sync.go dentro de Backend-Ascencio. RunCRMSync reintenta el trabajo
pendiente cada cinco segundos y las claves de origen evitan duplicados en reintentos.
