# Inventario de materia prima

## Datos iniciales

Al iniciar esta versión, una migración transaccional carga una sola vez los datos autorizados:

- INCA TOPS S.A., RUC 20100199743, y MICHELL Y CIA S.A., RUC 20100192650; moneda USD.
- 29 hilos comerciales y 35 variantes de título provenientes de los Excel proporcionados. Se conserva composición original, composición normalizada, fibras con porcentajes y título original/normalizado.
- Monedas PEN, USD y EUR; unidades KG, G, M, UNIDAD y PIEZA; 23 países iniciales.
- Áreas provisionales: Administración, Producción, Control de calidad, Comercial y ventas, Logística y almacén.
- Cargos provisionales: Encargado de administración, Tejedor, Encargado de calidad, Asesor de ventas y Encargado de almacén.
- Almacén de materia prima inicial, sin stock inventado.

Los datos fiscales provienen de la información entregada por el usuario, no de una consulta vigente a SUNAT. No se importan precios, contactos, colores ni cantidades inexistentes en los archivos. La familia de productos no se renombra todavía.

## Uso

1. Abre **Inventario de materia prima** en el menú. Filtra por proveedor o busca nombre, composición y título del hilo. En **Ver detalle** aparecen composición, lotes, colores, ubicación, existencias y movimientos.
2. En **Compras**, crea una compra para uno de los proveedores, en USD.
3. En el detalle de la compra abre **Hilos y recepción**. Selecciona un hilo de ese proveedor, cantidad en kg y precio USD/kg si ya lo conoces. Registrar la compra no incrementa el stock.
4. Al recibir físicamente el material, registra los kg recibidos, almacén y, opcionalmente, color y lote del proveedor. Se crea un lote y un movimiento de entrada. Se permiten recepciones parciales; no se puede recibir más de lo pendiente. Reenviar la misma recepción no duplica existencias.
5. En el detalle del hilo registra una salida por consumo, con kg y referencia. Se rechazan salidas superiores al stock disponible.

**Nm es el título del hilo, no una unidad de stock.** Este flujo almacena y recibe en kg. No convierte conos, metros ni títulos a kg sin datos reales de peso. Los precios opcionales desconocidos se muestran pendientes, no se inventan.

El detalle de compra bloquea cambios de proveedor o moneda cuando ya contiene hilos. Cada recepción conserva su vínculo con compra, proveedor y lote. Las salidas actuales registran consumo y referencia; la asignación automática a órdenes de producción queda para una etapa posterior.

## Proveedores

El formulario ya no pide forma de pago pactada ni Incoterm. Observaciones es opcional. Los valores históricos de esos campos, si existen, no se borran al editar.

## Verificación y activación

La primera compilación pasó pruebas HTTP sobre una base temporal aislada: importación sin stock, proveedor correcto, recepción parcial/completa, reenvío idempotente, consumo y protección contra stock negativo.

La compilación final está en `bin/trazabilidad-inventario-v2.exe`. Se confirmó que Smart App Control bloqueó este ejecutable sin firma. Por ello la versión anterior sigue atendiendo el puerto 5000. Este modo no permite una excepción por aplicación: hace falta resolver la firma y confianza de la nueva versión antes de activar sus pantallas. Véase `ejecucion-windows.md`. No se desactivó ni se eludió la protección.

El 07/10/2026, por solicitud explícita del usuario, se aplicó la migración directamente con PostgreSQL a **CRM_Ascencio**, mediante `scripts/apply-yarn-catalog.ps1`. Se verificaron 29 hilos, 35 variantes, 5 áreas, 5 cargos y ambos proveedores en USD. Se conservaron los dos clientes existentes; compras, lotes y movimientos permanecieron en cero. Respaldo previo: `bin/erp-before-yarn-catalog-20261007-010846.dump`. Los datos ya están en la base principal; la nueva interfaz de inventario sigue pendiente de activación.

Los scripts `scripts/check-inventory-setup.ps1` y `scripts/check-inventory-flow.ps1` utilizan únicamente la base `erp_inventory_check_20261007` y el puerto 5001. La preparación se niega a sobrescribir una base de prueba existente. No ejecutar el flujo sobre la base principal.

## Compras simuladas solicitadas por el usuario

El 07/10/2026 se cargaron en CRM_Ascencio dos compras recibidas de demostración, seis lotes y 75 kg. Códigos de compra: `COMP-DEMO-MP-20261007-INCA` y `COMP-DEMO-MP-20261007-MICHELL`. Lotes: `LOT-DEMO-MP-20261007-01` a `06`.

| Proveedor | Hilo | Título | Kg | USD/kg de prueba |
| --- | --- | --- | ---: | ---: |
| INCA TOPS | MUHU | 2/28 | 15 | 45 |
| INCA TOPS | ANTA | 2/16 | 12 | 32 |
| INCA TOPS | ALPAWOOL LIGHT | 2/14 | 10 | 38 |
| MICHELL | BABY ALPACA | 2/16 | 16 | 44 |
| MICHELL | FS ALPACA | 2/16 | 12 | 31 |
| MICHELL | CHIA | 2/32 | 10 | 35 |

Cantidades, precios y colores son ficticios. Subtotal de ejemplo: USD 2865, sin representar una factura, impuestos, pago ni deuda real. No se crearon registros de pago. Cada lote tiene entrada de inventario y saldo inicial cero para no contabilizarlo dos veces. La carga es transaccional e idempotente y se probó en la base aislada antes de aplicar a la principal. Respaldo previo: `bin/erp-before-demo-purchases-20261007-011421.dump`.

Se pueden ver ahora mismo en `/lotes?buscar=LOT-DEMO-MP-20261007` y en el detalle de cada compra del ERP existente. La pantalla nueva `/inventario` sigue pendiente de activar la versión nueva del ejecutable.
