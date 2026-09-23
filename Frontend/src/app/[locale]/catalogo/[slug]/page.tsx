import Image from 'next/image';
import {notFound} from 'next/navigation';
import {ProductBuyBox} from '@/components/commerce/product-buy-box';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {products} from '@/lib/catalog';
import {getProduct} from '@/lib/backend';

type Props={params:Promise<{locale:string;slug:string}>};
export function generateStaticParams(){return products.filter(p=>p.public).map(product=>({slug:product.slug}));}

export default async function ProductPage({params}:Props){
  const resolved=await params;await prepareLocalizedPage(Promise.resolve({locale:resolved.locale}));const product=await getProduct(resolved.slug,resolved.locale);if(!product||!product.public)notFound();
  return <><SiteHeader/><main className="product-page"><section className="product-gallery">{product.gallery.map((image,index)=><figure key={`${image}-${index}`}><Image src={image} fill priority={index===0} sizes="(max-width:800px) 100vw, 50vw" alt={index===0?product.name:''}/>{index===0&&<span>Ascencio · Huancayo</span>}</figure>)}</section><aside><ProductBuyBox product={product}/></aside><section className="product-origin"><div><p className="eyebrow">Origen documentado</p><h2>Una pieza que puede contar de dónde viene.</h2></div><p>Cada prenda estará vinculada a su lote, fibra y proceso de confección. La ficha de trazabilidad y su código QR se conectarán al backend operativo de Ascencio.</p></section></main><SiteFooter/></>;
}
