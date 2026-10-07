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
  return <><SiteHeader/><main className="shop-page"><CatalogExperience products={products}/></main><SiteFooter/></>;
}
