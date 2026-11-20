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
  const {add}=useCart();
  const [added,setAdded]=useState(false);
  const money=new Intl.NumberFormat(locale,{style:'currency',currency:'PEN',maximumFractionDigits:0});
  const quickAdd=()=>{if(!product.public){onRestricted();return;}add(product);setAdded(true);window.setTimeout(()=>setAdded(false),1800);};
  return <motion.article className={`product-card ${!product.public?'is-restricted':''}`} initial={{opacity:0,y:24}} whileInView={{opacity:1,y:0}} viewport={{once:true,amount:.15}} transition={{duration:.65}}>
    <div className="product-card-media">
      {product.public?<Link href={`/catalogo/${product.slug}`} aria-label={`${t('view')} ${product.name}`}><Image src={product.image} fill sizes="(max-width:720px) 100vw, 33vw" alt={product.name}/></Link>:<button onClick={onRestricted} aria-label={t('unlock')}><Image src={product.image} fill sizes="(max-width:720px) 100vw, 33vw" alt=""/><span className="restricted-veil"><LockKeyhole size={24} strokeWidth={1.2}/>{t('private')}</span></button>}
      {product.badge&&<span className="product-badge">{product.badge}</span>}
      {typeof product.stock==='number' && product.stock>0 && product.stock<=3 && <span className="product-stock-alert">{locale==='es'?`Últimas ${product.stock} unidades`:`Only ${product.stock} left`}</span>}
      <button className={`quick-add ${added?'is-added':''}`} onClick={quickAdd} disabled={product.stock===0} aria-label={`${t('add')} ${product.name}`}>{added?<Check size={17}/>:<Plus size={17}/>}<span>{added?t('added'):product.public?t('add'):t('unlock')}</span></button>
    </div>
    <div className="product-card-info"><h2>{product.name}</h2><strong>{product.public?money.format(product.price):t('onRequest')}</strong></div>
    <p className="product-card-description">{product.description}</p>
  </motion.article>;
}
