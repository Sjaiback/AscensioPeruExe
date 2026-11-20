# Límites de stock en el ecommerce

Verificación del 20 de noviembre de 2026 sobre la versión publicada en la VPS.

El carrito suma las cantidades de todas las variantes de un mismo producto.
El botón de añadir y los incrementos de cantidad se deshabilitan al alcanzar
el stock disponible. La selección múltiple de la ficha se agrega como una sola
operación; no informa éxito si la cantidad solicitada excede el saldo.

La interfaz consulta las existencias actuales cada 30 segundos y al recuperar
el foco de la ventana. El checkout comprueba el total contra ese stock antes
de continuar y antes de confirmar. El backend conserva la validación final
en su transacción, con bloqueo de filas mediante SELECT FOR UPDATE.

El catálogo muestra una alerta permanente debajo del nombre para existencias
entre 1 y 3 unidades y muestra Agotado al llegar a cero. La etiqueta utiliza
el stock vendible del servidor, no la cantidad restante para llenar el carrito.

## Resultados

Prueba de navegador automatizada con Chromium en contexto aislado. Solo se
interceptó la respuesta de productos en ese navegador, sin cambiar la BDD ni
enviar órdenes reales al checkout.

| Escenario | Resultado |
| --- | --- |
| Stock simulado de 2 y dos adiciones | Carrito persistido con cantidad 2 y botón deshabilitado |
| Actualización a stock simulado de 3 | Alerta Últimas 3 unidades visible |
| Actualización a stock simulado de 1 | Alerta Última unidad visible |
| Carrito previo de 2 con stock actual de 1 | Checkout bloquea el avance y solicita ajustar cantidad |
| Errores JavaScript del navegador | Ninguno en la prueba |
| Catálogo y login ERP por HTTPS | Ambos HTTP 200 después del despliegue |

Los tres productos publicados tenían 6, 10 y 6 unidades durante la revisión.
Por tanto, la alerta de últimas unidades no debía mostrarse en sus existencias
reales hasta que estas llegaran al umbral. No se redujo el stock para la prueba.
