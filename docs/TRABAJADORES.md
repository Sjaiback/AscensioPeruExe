# Registro de trabajadores

- El código se muestra al abrir el formulario y se asigna definitivamente al guardar. No se escribe manualmente.
- Selecciona un cargo existente o «+ Registrar un nuevo cargo». Para un cargo nuevo, escribe su nombre y selecciona un área. Se crean automáticamente el código del cargo y su rol de asignación.
- El área permite distinguir un mismo cargo en distintos departamentos. Un rol existente debe corresponder al cargo seleccionado.
- Registra el sueldo mensual base acordado en soles (PEN) o dólares (USD). Si aún no se definió, deja el monto vacío: aparecerá «Sin registrar», no cero.
- El sueldo aparece en la lista y en la ficha del trabajador; se modifica desde «Editar».
- Este campo no ejecuta pagos ni liquida planillas, beneficios, descuentos u horas extras.
- Cambiar el cargo cierra la asignación principal anterior y conserva el historial.

La migración de sueldo se aplica automáticamente al iniciar el ERP sobre su conexión DATABASE_URL. Es aditiva y no modifica los montos de trabajadores existentes.

Pruebas: `go test ./...`. Con ERP_TEST_DSN se ejecutan también las pruebas de registro contra un esquema temporal aislado; no agregan trabajadores en las tablas principales.
