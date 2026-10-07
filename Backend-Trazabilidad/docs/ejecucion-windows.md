# Ejecución del ERP en Windows

El 07/10/2026 se confirmó que Smart App Control estaba activo (`VerifiedAndReputablePolicyState=1`). El evento 3077 de CodeIntegrity registró el bloqueo de `trazabilidad-inventario-v2.exe`. El ejecutable compilado no tiene firma Authenticode y no se encontró un certificado de firma de código con clave privada disponible en los almacenes de certificados consultados.

Smart App Control no ofrece una excepción individual para permitir una aplicación bloqueada. Para distribuir y ejecutar esta aplicación con la protección habilitada, hace falta firmarla con un certificado de una autoridad reconocida o un servicio de firma compatible. No se modificaron políticas, no se desactivó la protección y no se renombraron ejecutables para eludir el bloqueo.

Referencias oficiales:

- https://support.microsoft.com/en-us/windows/security/threat-malware-protection/smart-app-control-frequently-asked-questions
- https://learn.microsoft.com/windows/apps/develop/smart-app-control/overview

El ERP anterior sigue atendiendo el puerto 5000. Las migraciones y compras de demostración solicitadas se aplicaron directamente en PostgreSQL con respaldo, independientemente del bloqueo del nuevo ejecutable. Las pantallas nuevas requieren ejecutar la nueva versión tras resolver su firma y confianza.

La versión nueva requiere la variable de entorno `DATABASE_URL`; el formato de configuración está en `.env.example`. Ya no incorpora una contraseña de base de datos en `main.go`. Las credenciales reales deben permanecer fuera del repositorio. Si una contraseña estuvo anteriormente en el historial publicado, eliminarla del código no la borra del historial: se recomienda reemplazarla y actualizar la configuración local.

Los ejecutables, respaldos de bases de datos, archivos `.env` y datos locales de runtime están excluidos de GitHub. Los scripts de demostración incluidos contienen únicamente cantidades, precios y colores ficticios explícitamente identificados como DEMO.
