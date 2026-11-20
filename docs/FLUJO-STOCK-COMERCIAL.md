# Stock de prendas terminadas y ventas web

Este flujo es para prendas listas para vender. No usa los lotes de trazabilidad de hilos ni de producción.

## Qué representa cada saldo

- **Disponibles:** unidades listas que todavía se pueden vender.
- **Reservadas:** unidades asociadas a pedidos web que ya salieron del saldo disponible, pero aún no se han despachado.
- **Tienda web:** mantiene `products.stock` como copia del saldo disponible para bloquear el checkout si no hay unidades. El ERP conserva el registro operativo y el historial de movimientos.

## Recorrido de una venta

1. En el ERP, registra la prenda y su stock comercial; al publicarla, ese saldo se envía al producto de la tienda.
2. El checkout verifica el saldo bajo bloqueo de fila. Si hay unidades, crea el pedido y resta la cantidad de `products.stock` en la misma transacción; dos compras simultáneas no pueden vender la misma unidad.
3. El puente durable sincroniza pedidos cada cinco segundos. Al importar el detalle, crea un movimiento de reserva en el ERP, resta unidades de **Disponibles** y las suma a **Reservadas**. La repetición de una sincronización no duplica el movimiento.
4. Si se cancela el pedido desde el ERP, se libera la reserva y la tienda devuelve las unidades una sola vez.
5. Al despachar, el ERP cierra las unidades reservadas como salida definitiva. La tienda ya las había descontado al comprarse, por lo que no se restan una segunda vez.
6. Cuando la tienda informa entre 1 y 3 unidades disponibles, el catálogo muestra **«Últimas N unidades»**. Con cero, muestra **«Agotado»**.

## Cómo demostrarlo en una presentación

1. En **Prendas para vender**, publica una prenda con 4 unidades.
2. En la tienda, confirma que el producto tiene 4 disponibles.
3. Realiza un pedido web por 1 unidad.
4. Espera la sincronización automática (hasta cinco segundos) y abre el pedido en el ERP: debe aparecer una unidad en **Reservadas** y tres en **Disponibles**.
5. En el catálogo, el producto debe mostrar **«Últimas 3 unidades»**.
6. Cancela el pedido y comprueba que vuelve a 4 disponibles y cero reservadas.
7. Repite el pedido y avanza hasta **Despachado**: debe quedar en 3 disponibles y cero reservadas.

La confirmación de pago es independiente del movimiento de stock: el checkout aparta la unidad para evitar sobreventa, aunque el pedido todavía esté pendiente de pago. La transición a producción sigue consumiendo hilo según la receta y no modifica otra vez el stock comercial de prendas terminadas.

## Tablas y código

- Tienda: `products.stock`, `orders.inventory_committed_at` y la transacción de `CreateCheckoutOrder` en `Backend-Ascencio/internal/store/store.go`.
- Sincronización web/ERP: outbox `crm_order_outbox` y `syncOrder` en `Backend-Ascencio/internal/store/commerce_sync.go`.
- ERP: `stock_productos` y `stock_producto_movimientos` en `Backend-Trazabilidad/stock_productos.go`.
- Estados/cancelación/despacho: `Backend-Trazabilidad/handlers_web_pedidos.go`.
- Etiqueta de pocas unidades: `Frontend/src/components/commerce/product-card.tsx` y `product-buy-box.tsx`.

La integración entre las dos bases usa una cola durable con reintentos, no una transacción distribuida: durante unos segundos el pedido puede estar en cola, pero el checkout ya descuenta stock y bloquea otra venta. Para probar el puente con bases aisladas, configura `SHOP_COMMERCE_TEST_DSN` y `ERP_COMMERCE_TEST_DSN` y ejecuta `go test ./internal/store -run TestCommerceBridgeIntegration` desde `Backend-Ascencio`.
