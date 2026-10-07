# Perfiles de clientes

## Particular (B2C)

Obligatorios: nombres, apellidos, correo electrónico.

Opcionales: teléfono, país, ciudad y dirección; documento personal (tipo y número juntos).
Tipos de documento: DNI (8 dígitos), CE, PASAPORTE y OTRO.
Clasificación automática: CONSUMIDOR. No utiliza razón social, nombre comercial, RUC,
condiciones de pago empresariales ni incoterm habitual.

## Empresa (B2B)

Obligatorios: razón social, RUC/Tax ID, país, nombre de contacto comercial,
correo electrónico y clasificación empresarial.
Clasificaciones: EMPRESA, DISTRIBUIDOR, BOUTIQUE, BROKER y OTRO.
Para Perú se valida un RUC de 11 dígitos (no se consulta SUNAT).

Opcionales: nombre comercial, teléfono, ciudad y dirección, condición de pago,
incoterm habitual y requisitos particulares.

## Administración común (ERP)

Código automático; perfil B2C/B2B; fecha de registro automática editable;
estado ACTIVO, INACTIVO o PROSPECTO;
canal DIRECTO, BROKER, FERIA, DIGITAL u OTRO (opcional);
moneda del catálogo, responsable comercial interno y observaciones (opcionales).

El canal es independiente del perfil: una empresa puede comprar por la web y
un particular puede comprar en una feria. La moneda y el país utilizan los
catálogos existentes del ERP. Dirección y documentación pueden solicitarse
cuando sean necesarias para un pedido; no bloquean el registro de un particular.

## Migración y seguridad de datos

La aplicación ejecuta una migración transaccional e idempotente al iniciar.
Respaldo inicial: clientes_respaldo_perfiles_20261006.
CONSUMIDOR pasa a B2C; las demás clasificaciones pasan a B2B.
Los nombres históricos se conservan completos sin adivinar apellidos.
Al editar un particular histórico se deben completar sus apellidos y correo.
Los códigos, pedidos, pagos y contactos secundarios se conservan.
El perfil no se cambia desde editar: evita convertir accidentalmente una identidad.

Las cuentas web se sincronizan automáticamente con B2C mediante la conexión
privada CRM_DATABASE_URL del backend de la tienda. Código estable: WEB-<id>.
La tienda es el origen de los datos personales; el ERP conserva la gestión interna.
Un perfil social incompleto aparece como PROSPECTO y pasa a ACTIVO cuando completa
nombres, apellidos, país y documento personal. No se transmite contraseña ni token social.
Los cambios pendientes se guardan en crm_customer_outbox y se reintentan cada 5 segundos.

El 6 de octubre de 2026 se vaciaron las 53 tablas activas por solicitud explícita.
Respaldo de datos: esquema erp_backup_20261007_022140 en CRM_Ascencio (hora UTC).
No se borraron las cuentas, productos ni pedidos de la base independiente de la tienda.
Los catálogos del ERP quedaron vacíos; ya no se insertan registros de ejemplo al iniciar.
