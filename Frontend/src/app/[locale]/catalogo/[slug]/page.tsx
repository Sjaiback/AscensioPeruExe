import {notFound} from 'next/navigation';
import {ProductBuyBox} from '@/components/commerce/product-buy-box';
import {ProductGallery} from '@/components/commerce/product-gallery';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {products} from '@/lib/catalog';
import {getProduct} from '@/lib/backend';
import {Link} from '@/i18n/navigation';
import {ChevronRight} from 'lucide-react';
import './product-detail.css';

type Props={params:Promise<{locale:string;slug:string}>};
export function generateStaticParams(){return products.filter(p=>p.public).map(product=>({slug:product.slug}));}

export default async function ProductPage({params}:Props){
  const resolved=await params;await prepareLocalizedPage(Promise.resolve({locale:resolved.locale}));const product=await getProduct(resolved.slug,resolved.locale);if(!product||!product.public)notFound();
  const es=resolved.locale==='es';
  return <><a className="pd-skip" href="#product-content">{es?'Saltar a la prenda':'Skip to product'}</a><SiteHeader/><main id="product-content" className="product-detail">
    <nav className="pd-breadcrumb" aria-label={es?'Ruta de navegación':'Breadcrumb'}><Link href="/catalogo">{es?'Prendas':'Knitwear'}</Link><ChevronRight size={12} aria-hidden="true"/><Link href={{pathname:'/catalogo',query:{categoria:product.category}}}>{product.category}</Link><ChevronRight size={12} aria-hidden="true"/><span aria-current="page">{product.name}</span></nav>
    <div className="pd-layout"><ProductGallery key={product.slug} images={product.gallery.length?product.gallery:[product.image]} name={product.name}/><aside className="pd-purchase-panel" aria-label={es?'Información y compra':'Product information and purchase'}><ProductBuyBox key={product.slug} product={product}/></aside></div>
  </main><SiteFooter/></>;
}
