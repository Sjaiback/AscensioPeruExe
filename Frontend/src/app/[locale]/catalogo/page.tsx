import {getTranslations} from 'next-intl/server';
import Image from 'next/image';
import {CatalogExperience} from '@/components/commerce/catalog-experience';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {getProducts} from '@/lib/backend';

type Props = {params: Promise<{locale: string}>};
export default async function CatalogPage({params}: Props) {
  const resolved = await params;
  await prepareLocalizedPage(Promise.resolve(resolved));
  const products = await getProducts(resolved.locale);
  const t = await getTranslations('Pages');
  const commerce = await getTranslations('Commerce');
  return <><SiteHeader/><main className="shop-page"><section className="catalog-masthead"><div className="catalog-masthead-copy"><p className="eyebrow">{t('catalogEyebrow')}</p><h1>{commerce('catalogTitle')}</h1><p>{commerce('catalogIntro')}</p><span>{products.length} piezas</span></div><figure><Image src="/media/source-07.webp" fill priority sizes="(max-width:720px) 100vw, 52vw" alt=""/></figure></section><CatalogExperience products={products}/></main><SiteFooter/></>;
}
