import {ArrowUpRight} from 'lucide-react';
import {getTranslations} from 'next-intl/server';
import {InteriorHero} from '@/components/layout/interior-hero';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';

type Props = {params: Promise<{locale: string}>};

export default async function ContactPage({params}: Props) {
  await prepareLocalizedPage(params);
  const t = await getTranslations('Pages');
  return <><SiteHeader/><main className="interior-page"><InteriorHero eyebrow={t('contactEyebrow')} title={t('contactTitle')} intro={t('contactIntro')} image="/media/source-12.webp"/><section className="contact-route"><p>Huancayo · Perú</p><a href="mailto:contacto@ascencioperu.com">{t('contactAction')}<ArrowUpRight strokeWidth={1.2}/></a><span>contacto@ascencioperu.com</span></section></main><SiteFooter/></>;
}
