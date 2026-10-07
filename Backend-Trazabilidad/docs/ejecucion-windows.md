# Ejecución del ERP en Windows

El 07/10/2026 se confirmó que Smart App Control estaba activo (`VerifiedAndReputablePolicyState=1`). El evento 3077 de CodeIntegrity registró el bloqueo de `trazabilidad-inventario-v2.exe`. El ejecutable compilado no tiene firma Authenticode y no se encontró un certificado de firma de código con clave privada disponible en los almacenes de certificados consultados.

Smart App Control no ofrece una excepción individual para permitir una aplicación bloqueada. Para distribuir y ejecutar esta aplicación con la protección habilitada, hace falta firmarla con un certificado de una autoridad reconocida o un servicio de firma compatible. No se modificaron políticas, no se desactivó la protección y no se renombraron ejecutables para eludir el bloqueo.

Referencias oficiales:

- https://support.microsoft.com/en-us/windows/security/threat-malware-protection/smart-app-control-frequently-asked-questions
- https://learn.microsoft.com/windows/apps/develop/smart-app-control/overview

El ERP anterior sigue atendiendo el puerto 5000. Las migraciones y compras de demostración solicitadas se aplicaron directamente en PostgreSQL con respaldo, independientemente del bloqueo del nuevo ejecutable. Las pantallas nuevas requieren ejecutar la nueva versión tras resolver su firma y confianza.

La versión nueva requiere la variable de entorno `DATABASE_URL`; el formato de configuración está en `.env.example`. Ya no incorpora una contraseña de base de datos en `main.go`. Las credenciales reales deben permanecer fuera del repositorio. Si una contraseña estuvo anteriormente en el historial publicado, eliminarla del código no la borra del historial: se recomienda reemplazarla y actualizar la configuración local.

Los ejecutables, respaldos de bases de datos, archivos `.env` y datos locales de runtime están excluidos de GitHub. Los scripts de demostración incluidos contienen únicamente cantidades, precios y colores ficticios explícitamente identificados como DEMO.

## Qué hace falta para futuras actualizaciones

1. Obtener acceso a un certificado de firma de código emitido por una autoridad reconocida, con su clave privada o token de firma, o a un servicio de firma compatible como el de Microsoft. La identidad del editor debe verificarse según las condiciones del proveedor. No se compró ni configuró ningún servicio durante esta tarea.
2. Incorporar la firma después de cada compilación, mediante SignTool del Windows SDK o el mecanismo del servicio elegido. Un binario recompilado cambia: firmar una versión no firma las siguientes.
3. Verificar la firma y la aceptación en Windows antes de detener la versión que funciona. Firmar también los demás binarios nuevos que se distribuyan. Los secretos y claves de firma nunca deben guardarse en GitHub.

Una exclusión del antivirus, ejecutar como administrador o activar Modo de desarrollador no equivale a una excepción individual de Smart App Control. Un certificado autofirmado agregado localmente tampoco debe suponerse compatible con la exigencia de un editor reconocido por Smart App Control.

Para desarrollo diario, otra opción es un entorno de desarrollo separado, por ejemplo Linux/WSL o una máquina virtual preparada para desarrollo, manteniendo este Windows protegido. Eso requiere preparar y verificar ese entorno; no está instalado ni configurado por esta tarea. No se ejecutó el ERP bloqueado por otra vía para eludir esta política.

Documentación de firma: https://learn.microsoft.com/en-us/windows/apps/develop/smart-app-control/code-signing-for-smart-app-control
