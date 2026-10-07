# Registro B2C y sincronización CRM

La conexión CRM_DATABASE_URL pertenece únicamente al backend y al archivo .env
local excluido de Git. Nunca debe publicarse como NEXT_PUBLIC ni enviarse al navegador.

## Datos personales

Obligatorios: firstName, lastName, email, country, documentType y documentNumber.
DNI: 8 dígitos. CE, PASAPORTE y OTRO: 4–30 caracteres alfanuméricos o guion.
No se admite RUC en el perfil particular. Teléfono, dirección y ciudad son opcionales.
La dirección se solicita si se completa ciudad. No se adivina cómo dividir nombres.

Google puede entregar correo verificado, nombre, given_name y family_name.
GitHub y Facebook utilizan los datos que entregue su proveedor con permiso del cliente.
Google y GitHub deben confirmar el correo; en GitHub se utiliza /user/emails,
no la dirección pública sin metadatos de verificación. Facebook, o un proveedor
que no entregue correo confirmado, solicita un código enviado al correo del cliente.
El código caduca, admite cinco intentos y tres envíos por intento de acceso.
El formulario de completar perfil confirma nombres y apellidos y solicita el documento.
Las credenciales de Google, GitHub y Facebook, verificación de documentos y correo
fueron trasladadas desde D:\PruebaApis\AscensioPeruGo\Backend\.env al .env privado
del proyecto actual. Las bases, sesiones y conexión CRM actuales se conservan.

customer_social_identities vincula el identificador estable del proveedor con
customer_id. Un correo confirmado igual al existente reutiliza esa cuenta.
La vinculación es transaccional, serializa altas simultáneas y no sobreescribe
documento, contraseña ni nombres que el cliente ya confirmó. Una identidad social
ya vinculada no cambia de cuenta si su proveedor modifica el correo.
Los correos con duplicados históricos no se fusionan destructivamente: requieren revisión.

## Flujo

POST /api/v1/auth/register crea una cuenta particular con perfil completo.
POST /api/v1/auth/profile requiere sesión y CSRF; nunca recibe el ID de otro cliente.
GET /api/v1/session expone profileComplete y los datos personales del propio cliente.
El header muestra el formulario cuando una sesión tiene el perfil incompleto.

Un trigger en customers encola alta y modificaciones personales, en la misma
transacción que los datos originales. La cola durable sobrevive a reinicios.
Cada cinco segundos el worker aplica una transacción en el CRM y confirma la
versión de la cola. Una modificación concurrente no queda descartada.
Si el CRM falla, la cuenta web y la tarea pendiente se conservan para reintentar.

El ERP recibe un cliente B2C CONSUMIDOR del canal DIGITAL, con código WEB-<id>,
contacto principal, documento personal y dirección cuando existe. El perfil
incompleto utiliza estado PROSPECTO; el completo ACTIVO. Solo se modifican datos
personales de la identidad web, no moneda, responsable interno ni observaciones.
No se sincronizan contraseñas, tokens sociales ni secretos.

Las cuentas web anteriores deben confirmar sus datos al entrar. No se importó
masivamente la base web al vaciar el ERP. Cada cuenta se sincroniza al crearse
o actualizarse; no se duplican clientes durante los reintentos.

## Comprobación local

En la implementación inicial go test ./... y tsc --noEmit pasaron. Se probó registro, login, actualización
personal, coincidencia en el CRM y repetición de la tarea sin duplicados.
La cuenta desechable fue eliminada después; las 53 tablas del ERP quedaron vacías.
El esquema de respaldo permanece separado de las tablas activas.

Para la ampliación OAuth, build y tsc --noEmit pasaron. Los tres botones y sus
redirecciones se verificaron; Google, GitHub y Facebook alcanzan sus pantallas de
acceso. Falta completar una autorización real con una cuenta del usuario para
validar la extracción y el retorno de cada proveedor. Windows bloqueó la ejecución
de los nuevos tests Go; no se deshabilitó ni eludió su política de seguridad.
