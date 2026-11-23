import type {LegalSection} from './legal-document';
export type LegalKind = 'terms' | 'privacy' | 'cookies';
export const legalSections: Record<LegalKind, LegalSection[]> = {
  terms: [
            {paragraphs: ['<strong>Ascencio Perú</strong> vende textiles tejidos a mano en alpaca y otras fibras. Estas condiciones rigen todas las compras realizadas en nuestro catálogo.']},
            {heading: '1. Producto', paragraphs: ['Las piezas artesanales pueden presentar variaciones de color, textura y medidas frente a la foto; son parte de su singularidad. La descripción de cada pieza indica composición, tejido y cuidados.']},
            {heading: '2. Precios y moneda', paragraphs: ['Los precios del catálogo público están en soles peruanos (S/), impuestos incluidos, y corresponden al mercado nacional. Ventas internacionales únicamente mediante cotización (incoterm y moneda se indican en la oferta).']},
            {heading: '3. Pedido y pago', paragraphs: ['Al confirmar el checkout registras un pedido cuyo estado inicial es "pendiente de pago". El taller confirma disponibilidad y te envía los datos de cobro (Yape/Plin, transferencia o link de pago). Solo tras la confirmación del pago el pedido queda formalizado.']},
            {heading: '4. Envío', list: ['Nacional: Shalom u Olva Courier. Se coordina la fecha y el costo al confirmar el pedido.', 'Los tiempos de entrega son referenciales y varían por destino.', 'El detalle de envío se confirma por WhatsApp o correo antes del despacho.']},
            {heading: '5. Garantía y cambios', paragraphs: ['Revisa tu pedido al recibirlo. Ante defectos o diferencias, escríbenos en un máximo de 7 días calendario. Las prendas de uso personal no son retornables salvo defecto de fábrica.']},
            {heading: '6. Devoluciones', paragraphs: ['Proceden ante defecto, error de envío o incumplimiento. Aprobada la devolución, coordinamos el recojo y la reposición o el reembolso según corresponda.']},
            {heading: '7. Libro de reclamaciones', paragraphs: ['Tienes derecho a registrar quejas y reclamos en nuestro <a href="/libro-reclamaciones">Libro de Reclamaciones</a>, con respuesta en los plazos de ley.']},
            {heading: '8. Ley aplicable', paragraphs: ['Estos términos se rigen por la legislación peruana. Para consultas: <a href="mailto:ventas@ascencioperu.com">ventas@ascencioperu.com</a>.']}
          ],
  privacy: [
            {paragraphs: ['Última actualización: 2026. <strong>Ascencio Perú</strong> trata tus datos personales conforme a la Ley N.° 29733 (Protección de Datos Personales) y su reglamento.']},
            {heading: '1. Datos que recogemos', list: ['<strong>Compras:</strong> nombre, correo, teléfono, documento de identidad, dirección y datos de envío necesarios para tu pedido.', '<strong>Cuenta de cliente:</strong> los anteriores más contraseña cifrada y preferencias.', '<strong>Formularios:</strong> contacto, cotizaciones y libro de reclamaciones.', '<strong>Técnicos:</strong> dirección IP, país aproximado y agente de usuario con fines de seguridad y estadística.']},
            {heading: '2. Finalidades', list: ['Procesar y entregar pedidos, incluyendo la coordinación con los agentes de envío (Shalom, Olva Courier).', 'Responder consultas y emitir cotizaciones de exportación.', 'Gestionar el libro de reclamaciones según el Código de Protección al Consumidor.', 'Prevención de fraude y mantenimiento técnico.', 'Marketing solo con tu consentimiento.']},
            {heading: '3. Base legal', paragraphs: ['La ejecución de la compra, tu solicitud expresa (formularios) y el cumplimiento de obligaciones legales. El consentimiento para cookies de análisis y marketing puede retirarse en cualquier momento.']},
            {heading: '4. Conservación', paragraphs: ['Conservamos los datos el tiempo necesario: pedidos y reclamos al menos 7 años por obligación tributaria y del consumidor; datos de cuenta mientras la cuenta esté activa.']},
            {heading: '5. Tus derechos (ARCO)', paragraphs: ['Puedes solicitar acceso, rectificación, cancelación y oposición escribiendo a <a href="mailto:ventas@ascencioperu.com">ventas@ascencioperu.com</a> identificándote con tu documento y correo registrado. Respondemos en los plazos legales.']},
            {heading: '6. Compartir datos', paragraphs: ['Solo los agentes de envío (para entregas), proveedores de pago (si eliges tarjeta) y autoridades cuando la ley lo exija. Nunca vendemos tus datos.']},
            {heading: '7. Seguridad', paragraphs: ['Uso de HTTPS, contraseñas cifradas con bcrypt, cookies firmadas y acceso restringido a la base de datos.']}
          ],
  cookies: [
            {paragraphs: ['En <strong>Ascencio Perú</strong> usamos cookies y tecnologías similares para hacer funcionar el sitio, recordar tu carrito y, solo con tu permiso, medir la audiencia y personalizar la publicidad.']},
            {heading: 'Qué son las cookies', paragraphs: ['Son pequeños archivos de texto que el navegador guarda en tu dispositivo cuando visitas una página web.']},
            {heading: 'Qué cookies usamos', list: ['<strong>Necesarias:</strong> mantienen tu sesión y carrito (cookie <em>ascencio_session</em>). Sin ellas el sitio no funciona.', '<strong>Análisis:</strong> Google Analytics, solo tras tu consentimiento.', '<strong>Marketing:</strong> Google Ads, solo tras tu consentimiento.']},
            {heading: 'Cómo gestionarlas', paragraphs: ['En el banner puedes elegir "Solo necesarias" o "Aceptar todas" en cualquier momento. También puedes borrarlas desde la configuración de tu navegador. Retirar el consentimiento no afecta la funcionalidad básica de la tienda.']},
            {heading: 'Contacto', paragraphs: ['Dudas sobre esta política: <a href="mailto:ventas@ascencioperu.com">ventas@ascencioperu.com</a>.']}
          ],
};
