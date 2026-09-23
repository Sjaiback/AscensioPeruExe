import type {Metadata} from 'next';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {LegalDocument} from '@/components/legal/legal-document';
import {legalCopy} from '@/components/legal/legal-copy';

type Props = {params: Promise<{locale: string}>};

export async function generateMetadata({params}: Props): Promise<Metadata> {
  const {locale} = await params;
  return {title: legalCopy[locale]?.privacy.title};
}

export default async function PrivacidadPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(Promise.resolve({locale}));
  const copy = legalCopy[locale] ?? legalCopy.es!;
  return (
    <>
      <SiteHeader/>
      <main className="interior-page">
        <LegalDocument
          eyebrow={copy.privacy.eyebrow}
          title={copy.privacy.title}
          intro={copy.privacy.intro}
          image="/media/source-03.webp"
          sections={[
            {paragraphs: ['Última actualización: 2026. <strong>Ascencio Perú</strong> trata tus datos personales conforme a la Ley N.° 29733 (Protección de Datos Personales) y su reglamento.']},
            {heading: '1. Datos que recogemos', list: ['<strong>Compras:</strong> nombre, correo, teléfono, documento de identidad, dirección y datos de envío necesarios para tu pedido.', '<strong>Cuenta de cliente:</strong> los anteriores más contraseña cifrada y preferencias.', '<strong>Formularios:</strong> contacto, cotizaciones y libro de reclamaciones.', '<strong>Técnicos:</strong> dirección IP, país aproximado y agente de usuario con fines de seguridad y estadística.']},
            {heading: '2. Finalidades', list: ['Procesar y entregar pedidos, incluyendo la coordinación con los agentes de envío (Shalom, Olva Courier).', 'Responder consultas y emitir cotizaciones de exportación.', 'Gestionar el libro de reclamaciones según el Código de Protección al Consumidor.', 'Prevención de fraude y mantenimiento técnico.', 'Marketing solo con tu consentimiento.']},
            {heading: '3. Base legal', paragraphs: ['La ejecución de la compra, tu solicitud expresa (formularios) y el cumplimiento de obligaciones legales. El consentimiento para cookies de análisis y marketing puede retirarse en cualquier momento.']},
            {heading: '4. Conservación', paragraphs: ['Conservamos los datos el tiempo necesario: pedidos y reclamos al menos 7 años por obligación tributaria y del consumidor; datos de cuenta mientras la cuenta esté activa.']},
            {heading: '5. Tus derechos (ARCO)', paragraphs: ['Puedes solicitar acceso, rectificación, cancelación y oposición escribiendo a <a href="mailto:ventas@ascencioperu.com">ventas@ascencioperu.com</a> identificándote con tu documento y correo registrado. Respondemos en los plazos legales.']},
            {heading: '6. Compartir datos', paragraphs: ['Solo los agentes de envío (para entregas), proveedores de pago (si eliges tarjeta) y autoridades cuando la ley lo exija. Nunca vendemos tus datos.']},
            {heading: '7. Seguridad', paragraphs: ['Uso de HTTPS, contraseñas cifradas con bcrypt, cookies firmadas y acceso restringido a la base de datos.']}
          ]}
        />
      </main>
      <SiteFooter/>
    </>
  );
}