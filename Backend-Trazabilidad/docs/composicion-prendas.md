# Composición de prendas por hilos

La ficha de producto ahora utiliza tarjetas. Cada tarjeta permite seleccionar un hilo del catálogo de proveedor y título, ver sus fibras y asignar un porcentaje de participación por peso. No se seleccionan fibras genéricas ni se marca manualmente un hilo principal.

1. Seleccionar el hilo.
2. Indicar su aporte porcentual, con hasta dos decimales.
3. Añadir otros hilos si corresponde. No repetir la misma variante.
4. Completar exactamente 100 % y pulsar **Aplicar composición**.
5. Guardar el producto. Cambiar un hilo o porcentaje requiere volver a aplicar.

La fórmula es: porcentaje final de una fibra = suma de (porcentaje de participación de cada hilo × porcentaje de esa fibra en el hilo / 100).

Ejemplo: 50 % de un hilo 30 % Baby Alpaca / 70 % Superfine y 50 % de otro 20 % Baby Alpaca / 80 % Superfine producen 25 % Baby Alpaca / 75 % Superfine.

Se guardan dos datos distintos: `producto_composicion` conserva la receta de hilos y participaciones; `producto_fibras_calculadas` conserva las fibras finales calculadas en el servidor. La pantalla de detalle muestra ambas, y el formulario de publicación web usa las fibras finales como composición predeterminada. No se descuenta inventario al definir una receta.

El servidor no acepta porcentajes fuera de rango, más de dos decimales, sumas distintas de 100 %, hilos desconocidos o repetidos, ni composiciones inválidas del catálogo. Las fibras se agrupan por nombre normalizado. El redondeo a dos decimales distribuye el residuo para que el resultado visible sume 100 %.

Las composiciones antiguas por categorías no se convierten arbitrariamente en recetas de hilos. Se avisa en el formulario y deben definirse los hilos antes de reemplazarlas al guardar.

Verificación: compilación del ERP y de las pruebas Go, más ejecución de pruebas JavaScript de cálculo, errores, redondeo y las 35 variantes reales del catálogo. No se ejecutó el binario de pruebas Go porque Windows bloqueó previamente ejecutables de ese tipo. La versión nueva del ERP sigue pendiente de resolver su firma y confianza en Smart App Control.

La tabla `producto_fibras_calculadas` ya está creada en la base principal `CRM_Ascencio` con respaldo previo `bin/erp-before-composition-20261007-013058.dump`. Se verificaron 35 variantes de hilos y 75 kg de stock DEMO. No se asignaron recetas arbitrarias a prendas: hay cero composiciones calculadas guardadas hasta que el usuario defina y guarde sus mezclas.

El servidor actual del puerto 5000 todavía utiliza `bin/trazabilidad.exe`, la versión anterior. La comprobación HTTP de `/productos/nuevo` confirma que el selector nuevo no está activo. Compilar el ejecutable actualizado no implica haberlo puesto en ejecución.
