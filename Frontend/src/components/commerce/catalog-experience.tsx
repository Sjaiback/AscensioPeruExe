'use client';

import * as Dialog from '@radix-ui/react-dialog';
import {Search, SlidersHorizontal, X} from 'lucide-react';
import {useTranslations} from 'next-intl';
import {useMemo,useState} from 'react';
import type {Product} from '@/lib/catalog';
import {ProductCard} from './product-card';

export function CatalogExperience({products}:{products:Product[]}){
  const t=useTranslations('Commerce');
  const categories=['all',...Array.from(new Set(products.filter(p=>p.public).map(p=>p.category)))];
  const [category,setCategory]=useState(()=>{
    if(typeof window==='undefined')return 'all';
    const requested=new URLSearchParams(window.location.search).get('categoria');
    return requested&&categories.includes(requested)?requested:'all';
  });
  const [query,setQuery]=useState('');
  const [sort,setSort]=useState('featured');
  const [leadOpen,setLeadOpen]=useState(false);
  const visible=useMemo(()=>{
    const filtered=products.filter(product=>(category==='all'||product.category===category)&&(product.name+' '+product.fiber+' '+product.description).toLowerCase().includes(query.toLowerCase()));
    return [...filtered].sort((a,b)=>sort==='price-asc'?a.price-b.price:sort==='price-desc'?b.price-a.price:sort==='name'?a.name.localeCompare(b.name,'es'):0);
  },[category,query,sort,products]);
  return <>
    <header className="catalog-intro">
      <p className="catalog-intro-eyebrow">ASCENCIO PERÚ <span>/</span> COLECCIÓN</p>
      <h1>Nuestra <em>Colección</em></h1>
      <p className="catalog-intro-lead">Piezas que celebran la tradición textil peruana a través de una elegancia contemporánea.</p>
      <span className="catalog-intro-rule" aria-hidden="true" />
    </header>
    <section className="catalog-toolbar" aria-label={t('filters')}>
      <div className="catalog-categories">{categories.map(item=><button type="button" className={category===item?'is-active':''} onClick={()=>setCategory(item)} key={item}>{item==='all'?t('all'):item}</button>)}</div>
      <label className="catalog-search"><Search size={17} strokeWidth={1.3}/><input value={query} onChange={event=>setQuery(event.target.value)} placeholder={t('search')}/></label>
      <label className="catalog-sort"><span>Ordenar</span><select value={sort} onChange={event=>setSort(event.target.value)} aria-label="Ordenar productos"><option value="featured">Destacados</option><option value="price-asc">Precio menor</option><option value="price-desc">Precio mayor</option><option value="name">Nombre</option></select></label>
      <button type="button" className="filter-summary" aria-label={t('filters')}><SlidersHorizontal size={17}/></button>
    </section>
    <p className="catalog-result-count" aria-live="polite">{visible.length} {visible.length===1?'pieza':'piezas'}</p>
    <section className="commerce-grid" aria-live="polite">{visible.map(product=><ProductCard product={product} onRestricted={()=>setLeadOpen(true)} key={product.slug}/>)}</section>
    {visible.length===0&&<section className="catalog-empty"><h2>{t('noResults')}</h2><button onClick={()=>{setQuery('');setCategory('all');}}>{t('clear')}</button></section>}
    <Dialog.Root open={leadOpen} onOpenChange={setLeadOpen}><Dialog.Portal><Dialog.Overlay className="lead-overlay"/><Dialog.Content className="lead-dialog"><Dialog.Close aria-label={t('close')}><X/></Dialog.Close><p className="eyebrow">{t('private')}</p><Dialog.Title>{t('leadTitle')}</Dialog.Title><Dialog.Description>{t('leadBody')}</Dialog.Description><form onSubmit={event=>event.preventDefault()}><label>{t('email')}<input type="email" placeholder="nombre@correo.com" required/></label><button className="solid-action">{t('requestAccess')}</button></form><small>{t('leadPrivacy')}</small></Dialog.Content></Dialog.Portal></Dialog.Root>
  </>;
}
