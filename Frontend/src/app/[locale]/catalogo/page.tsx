import {CatalogExperience} from '@/components/commerce/catalog-experience';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {getProducts} from '@/lib/backend';

type Props = {params: Promise<{locale: string}>; searchParams: Promise<{categoria?: string | string[]}>};
export default async function CatalogPage({params, searchParams}: Props) {
  const resolved = await params;
  await prepareLocalizedPage(Promise.resolve(resolved));
  const products = await getProducts(resolved.locale);
  const {categoria} = await searchParams;
  const category = typeof categoria === 'string' ? categoria : undefined;
  return <><SiteHeader/><main className="shop-page"><CatalogExperience key={category ?? 'all'} products={products} initialCategory={category}/></main><SiteFooter/></>;
}
