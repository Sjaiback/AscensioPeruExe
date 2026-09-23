'use client';

import * as Dialog from '@radix-ui/react-dialog';
import {Search, SlidersHorizontal, X} from 'lucide-react';
import {useTranslations} from 'next-intl';
import {useMemo,useState} from 'react';
import type {Product} from '@/lib/catalog';
import {ProductCard} from './product-card';

export function CatalogExperience({products}:{products:Product[]}){
  const t=useTranslations('Commerce');
  const [category,setCategory]=useState('all');
  const [query,setQuery]=useState('');
  const [leadOpen,setLeadOpen]=useState(false);
  const categories=['all',...Array.from(new Set(products.filter(p=>p.public).map(p=>p.category)))];
  const visible=useMemo(()=>products.filter(product=>(category==='all'||product.category===category)&&(product.name+' '+product.fiber).toLowerCase().includes(query.toLowerCase())),[category,query,products]);
  return <>
    <section className="catalog-toolbar" aria-label={t('filters')}><div className="catalog-categories">{categories.map(item=><button className={category===item?'is-active':''} onClick={()=>setCategory(item)} key={item}>{item==='all'?t('all'):item}</button>)}</div><label className="catalog-search"><Search size={17} strokeWidth={1.3}/><input value={query} onChange={event=>setQuery(event.target.value)} placeholder={t('search')}/></label><button className="filter-summary" aria-label={t('filters')}><SlidersHorizontal size={17}/></button></section>
    <section className="commerce-grid" aria-live="polite">{visible.map(product=><ProductCard product={product} onRestricted={()=>setLeadOpen(true)} key={product.slug}/>)}</section>
    {visible.length===0&&<section className="catalog-empty"><h2>{t('noResults')}</h2><button onClick={()=>{setQuery('');setCategory('all');}}>{t('clear')}</button></section>}
    <section className="catalog-promise"><p>{t('promiseEyebrow')}</p><h2>{t('promiseTitle')}</h2><div><article><strong>01</strong><span>{t('promiseOrigin')}</span></article><article><strong>02</strong><span>{t('promiseFiber')}</span></article><article><strong>03</strong><span>{t('promiseCare')}</span></article></div></section>
    <Dialog.Root open={leadOpen} onOpenChange={setLeadOpen}><Dialog.Portal><Dialog.Overlay className="lead-overlay"/><Dialog.Content className="lead-dialog"><Dialog.Close aria-label={t('close')}><X/></Dialog.Close><p className="eyebrow">{t('private')}</p><Dialog.Title>{t('leadTitle')}</Dialog.Title><Dialog.Description>{t('leadBody')}</Dialog.Description><form onSubmit={event=>event.preventDefault()}><label>{t('email')}<input type="email" placeholder="nombre@correo.com" required/></label><button className="solid-action">{t('requestAccess')}</button></form><small>{t('leadPrivacy')}</small></Dialog.Content></Dialog.Portal></Dialog.Root>
  </>;
}
