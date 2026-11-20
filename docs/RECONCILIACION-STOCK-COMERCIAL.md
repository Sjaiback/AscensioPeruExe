# Stock comercial coherente entre ERP y ecommerce

El ERP es la referencia del saldo vendible. La tienda descuenta unidades al crear
un pedido y publica el trabajo de importación; la reserva correspondiente se
registra de forma idempotente en el ERP.

Después de importar pedidos y cambios de estado, el puente reconcilia el stock
vendible de la tienda con unidades_disponibles del ERP. Las unidades reservadas
no se agregan a lo que puede comprar otro cliente.

La reconciliación bloquea los productos de comercio en el mismo orden por slug
que utiliza el checkout. Solo aumenta el saldo hasta el del ERP si la cola de
pedidos está vacía después de adquirir los bloqueos. Con importaciones pendientes
solo permite reducciones, incluso si falla una importación. Así no restaura un saldo anterior cuando
una compra web acaba de descontar unidades pero aún no fue importada al ERP.
La comprobación se realiza en cada ciclo de sincronización de cinco segundos.

La prueba TestCommercialStockReconciliation se ejecutó contra PostgreSQL local
en esquemas temporales propios y terminó PASS. Comprueba la corrección de 3 a 0
unidades cuando el ERP dispone de 0, conserva 10 reservadas, admite reposición,
respeta el saldo descontado de un checkout pendiente, actualiza el snapshot y
mantiene el resultado estable al repetir la reconciliación.

Archivo principal: Backend-Ascencio/internal/store/commercial_stock.go.
Invocación: Store.SyncCommerce, después de flushOrders y syncERPOrderProgress.
