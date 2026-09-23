import type {Metadata} from 'next';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {LegalDocument} from '@/components/legal/legal-document';
import {legalCopy} from '@/components/legal/legal-copy';

type Props = {params: Promise<{locale: string}>};

export async function generateMetadata({params}: Props): Promise<Metadata> {
  const {locale} = await params;
  return {title: legalCopy[locale]?.cookies.title};
}

export default async function CookiesPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(Promise.resolve({locale}));
  const copy = legalCopy[locale] ?? legalCopy.es!;
  return (
    <>
      <SiteHeader/>
      <main className="interior-page">
        <LegalDocument
          eyebrow={copy.cookies.eyebrow}
          title={copy.cookies.title}
          intro={copy.cookies.intro}
          image="/media/source-02.webp"
          sections={[
            {paragraphs: ['En <strong>Ascencio Perú</strong> usamos cookies y tecnologías similares para hacer funcionar el sitio, recordar tu carrito y, solo con tu permiso, medir la audiencia y personalizar la publicidad.']},
            {heading: 'Qué son las cookies', paragraphs: ['Son pequeños archivos de texto que el navegador guarda en tu dispositivo cuando visitas una página web.']},
            {heading: 'Qué cookies usamos', list: ['<strong>Necesarias:</strong> mantienen tu sesión y carrito (cookie <em>ascencio_session</em>). Sin ellas el sitio no funciona.', '<strong>Análisis:</strong> Google Analytics, solo tras tu consentimiento.', '<strong>Marketing:</strong> Google Ads, solo tras tu consentimiento.']},
            {heading: 'Cómo gestionarlas', paragraphs: ['En el banner puedes elegir "Solo necesarias" o "Aceptar todas" en cualquier momento. También puedes borrarlas desde la configuración de tu navegador. Retirar el consentimiento no afecta la funcionalidad básica de la tienda.']},
            {heading: 'Contacto', paragraphs: ['Dudas sobre esta política: <a href="mailto:ventas@ascencioperu.com">ventas@ascencioperu.com</a>.']}
          ]}
        />
      </main>
      <SiteFooter/>
    </>
  );
}