'use client';

import {ArrowUpRight} from 'lucide-react';
import {useTranslations} from 'next-intl';
import {Link} from '@/i18n/navigation';
import {products} from '@/lib/catalog';
import {ProductCard} from './product-card';

export function HomeCollection(){const pages=useTranslations('Pages');const nav=useTranslations('Navigation');return <section className="home-collection"><header><div><p className="eyebrow">{pages('catalogEyebrow')}</p><h2>{pages('catalogTitle')}</h2></div><Link href="/catalogo">{nav('collection')}<ArrowUpRight size={17} strokeWidth={1.3}/></Link></header><div className="commerce-grid">{products.filter(product=>product.public).slice(0,3).map(product=><ProductCard key={product.slug} product={product} onRestricted={()=>{}}/>)}</div></section>}
