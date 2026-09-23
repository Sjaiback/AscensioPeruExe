import type {Metadata} from 'next';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {LegalDocument} from '@/components/legal/legal-document';
import {legalCopy} from '@/components/legal/legal-copy';

type Props = {params: Promise<{locale: string}>};

export async function generateMetadata({params}: Props): Promise<Metadata> {
  const {locale} = await params;
  return {title: legalCopy[locale]?.terms.title};
}

export default async function TerminosPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(Promise.resolve({locale}));
  const copy = legalCopy[locale] ?? legalCopy.es!;
  return (
    <>
      <SiteHeader/>
      <main className="interior-page">
        <LegalDocument
          eyebrow={copy.terms.eyebrow}
          title={copy.terms.title}
          intro={copy.terms.intro}
          image="/media/source-12.webp"
          sections={[
            {paragraphs: ['<strong>Ascencio Perú</strong> vende textiles tejidos a mano en alpaca y otras fibras. Estas condiciones rigen todas las compras realizadas en nuestro catálogo.']},
            {heading: '1. Producto', paragraphs: ['Las piezas artesanales pueden presentar variaciones de color, textura y medidas frente a la foto; son parte de su singularidad. La descripción de cada pieza indica composición, tejido y cuidados.']},
            {heading: '2. Precios y moneda', paragraphs: ['Los precios del catálogo público están en soles peruanos (S/), impuestos incluidos, y corresponden al mercado nacional. Ventas internacionales únicamente mediante cotización (incoterm y moneda se indican en la oferta).']},
            {heading: '3. Pedido y pago', paragraphs: ['Al confirmar el checkout registras un pedido cuyo estado inicial es "pendiente de pago". El taller confirma disponibilidad y te envía los datos de cobro (Yape/Plin, transferencia o link de pago). Solo tras la confirmación del pago el pedido queda formalizado.']},
            {heading: '4. Envío', list: ['Nacional: Shalom u Olva Courier. Se coordina la fecha y el costo al confirmar el pedido.', 'Los tiempos de entrega son referenciales y varían por destino.', 'El detalle de envío se confirma por WhatsApp o correo antes del despacho.']},
            {heading: '5. Garantía y cambios', paragraphs: ['Revisa tu pedido al recibirlo. Ante defectos o diferencias, escríbenos en un máximo de 7 días calendario. Las prendas de uso personal no son retornables salvo defecto de fábrica.']},
            {heading: '6. Devoluciones', paragraphs: ['Proceden ante defecto, error de envío o incumplimiento. Aprobada la devolución, coordinamos el recojo y la reposición o el reembolso según corresponda.']},
            {heading: '7. Libro de reclamaciones', paragraphs: ['Tienes derecho a registrar quejas y reclamos en nuestro <a href="/libro-reclamaciones">Libro de Reclamaciones</a>, con respuesta en los plazos de ley.']},
            {heading: '8. Ley aplicable', paragraphs: ['Estos términos se rigen por la legislación peruana. Para consultas: <a href="mailto:ventas@ascencioperu.com">ventas@ascencioperu.com</a>.']}
          ]}
        />
      </main>
      <SiteFooter/>
    </>
  );
}