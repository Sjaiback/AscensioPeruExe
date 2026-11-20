'use client';

import Image from 'next/image';
import {Check, LockKeyhole, Plus} from 'lucide-react';
import {motion} from 'motion/react';
import {useLocale, useTranslations} from 'next-intl';
import {useState} from 'react';
import {Link} from '@/i18n/navigation';
import type {Product} from '@/lib/catalog';
import {useCart} from './cart-provider';

export function ProductCard({product,onRestricted}:{product:Product;onRestricted:()=>void}){
  const t=useTranslations('Commerce');
  const locale=useLocale();
  const {add,stockFor,remainingFor}=useCart();
  const stock=stockFor(product);const remaining=remainingFor(product);
  const [added,setAdded]=useState(false);
  const money=new Intl.NumberFormat(locale,{style:'currency',currency:'PEN',maximumFractionDigits:0});
  const quickAdd=()=>{if(!product.public){onRestricted();return;}if(remaining<1)return;add(product);setAdded(true);window.setTimeout(()=>setAdded(false),1800);};
  return <motion.article className={`product-card ${!product.public?'is-restricted':''}`} initial={{opacity:0,y:24}} whileInView={{opacity:1,y:0}} viewport={{once:true,amount:.15}} transition={{duration:.65}}>
    <div className="product-card-media">
      {product.public?<Link href={`/catalogo/${product.slug}`} aria-label={`${t('view')} ${product.name}`}><Image src={product.image} fill sizes="(max-width:720px) 100vw, 33vw" alt={product.name}/></Link>:<button onClick={onRestricted} aria-label={t('unlock')}><Image src={product.image} fill sizes="(max-width:720px) 100vw, 33vw" alt=""/><span className="restricted-veil"><LockKeyhole size={24} strokeWidth={1.2}/>{t('private')}</span></button>}
      {product.badge&&<span className="product-badge">{product.badge}</span>}
      <button className={`quick-add ${added?'is-added':''}`} onClick={quickAdd} disabled={product.public&&remaining===0} aria-label={`${t('add')} ${product.name}`}>{added?<Check size={17}/>:<Plus size={17}/>}<span>{added?t('added'):!product.public?t('unlock'):stock===0?(locale==='es'?'Agotado':'Sold out'):remaining===0?(locale==='es'?'Todo el stock en tu bolsa':'All stock in your bag'):t('add')}</span></button>
    </div>
    <div className="product-card-info"><h2>{product.name}</h2><strong>{product.public?money.format(product.price):t('onRequest')}</strong></div>
    {stock<=3&&<p className="product-stock-notice" role="status">{stock===0?(locale==='es'?'Agotado':'Sold out'):locale==='es'?(stock===1?'Última unidad':`Últimas ${stock} unidades`):`Only ${stock} left`}</p>}
    <p className="product-card-description">{product.description}</p>
  </motion.article>;
}
