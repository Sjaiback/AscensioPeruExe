'use client';

import * as Dialog from '@radix-ui/react-dialog';
import Image from 'next/image';
import {ChevronRight, Menu, Search, X} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {useEffect, useRef, useState} from 'react';
import {Link, usePathname} from '@/i18n/navigation';
import {LocaleSwitcher} from './locale-switcher';
import {CartDrawer} from '@/components/commerce/cart-drawer';
import {AccountTrigger} from '@/components/account/account-trigger';

const links = [
  ['home', '/'],
  ['story', '/historia'],
  ['heritage', '/oficio'],
  ['collection', '/catalogo'],
  ['contact', '/contacto']
] as const;

const storefrontRoutes = [
  ['home', '/'],
  ['catalog', '/catalogo'],
  ['homeware', '/catalogo?categoria=Deco%20y%20hogar'],
  ['about', '/acerca-de-nosotros'],
  ['story', '/historia']
] as const;

const storeLabels = {
  es: ['Inicio', 'Prendas de Alpaca', 'Deco y Hogar', 'Acerca de nosotros', 'Nuestra historia'],
  en: ['Home', 'Alpaca Clothing', 'Decor & Home', 'About us', 'Our story'],
  it: ['Home', 'Abbigliamento in alpaca', 'Decoro e casa', 'Chi siamo', 'La nostra storia'],
  fr: ['Accueil', 'Vêtements en alpaga', 'Déco et maison', 'À propos de nous', 'Notre histoire'],
  pl: ['Start', 'Odzież z alpaki', 'Dekoracje i dom', 'O nas', 'Nasza historia']
} as const;

export function SiteHeader({storefront = true}:{storefront?: boolean}) {
  const t = useTranslations('Navigation');
  const locale=useLocale();
  const pathname=usePathname();
  const isHome=pathname==='/';
  const labels=storeLabels[locale as keyof typeof storeLabels]??storeLabels.en;
  const storefrontLinks=storefrontRoutes.map(([key,href], index)=>[key,href,labels[index]] as const);
  const activeLinks=storefront?storefrontLinks:links.map(([key,href])=>[key,href,t(key)] as const);
  const [compact, setCompact] = useState(false);
  const [megaOpen, setMegaOpen] = useState(false);
  const megaCloseTimer=useRef<ReturnType<typeof setTimeout>|null>(null);
  const megaCategories=[
    {name:'Ruanas',image:'/media/source-05.webp'},
    {name:'Ponchos',image:'/media/source-07.webp'},
    {name:'Accesorios',image:'/media/source-01.webp'},
    {name:'Archivo privado',image:'/media/source-12.webp'},
  ];

  const openMega=()=>{
    if(megaCloseTimer.current) clearTimeout(megaCloseTimer.current);
    setMegaOpen(true);
  };
  const scheduleMegaClose=()=>{
    if(megaCloseTimer.current) clearTimeout(megaCloseTimer.current);
    megaCloseTimer.current=setTimeout(()=>setMegaOpen(false),220);
  };

  useEffect(() => {
    const onScroll = () => setCompact(window.scrollY > 48);
    onScroll();
    window.addEventListener('scroll', onScroll, {passive: true});
    return () => {
      window.removeEventListener('scroll', onScroll);
      if(megaCloseTimer.current) clearTimeout(megaCloseTimer.current);
    };
  }, []);

  return (<>
    {storefront&&<div className="global-notice">{locale==='es'?'Envío gratuito en Perú desde S/ 350':'Complimentary shipping in Peru from S/ 350'}</div>}
    <header onMouseLeave={()=>{if(megaCloseTimer.current) clearTimeout(megaCloseTimer.current); setMegaOpen(false);}} className={`site-header ${storefront ? 'is-storefront' : ''} ${isHome ? 'is-home' : ''} ${compact ? 'is-compact' : ''}`}>
      <Link className="brand-lockup" href="/" aria-label="Ascencio Perú — Inicio">
        <Image src="/brand/ascencio-horizontal.png" width={230} height={104} alt="Ascencio Perú" priority/>
      </Link>

      <nav className="desktop-navigation" aria-label="Navegación principal">
        {activeLinks.map(([key, href, label]) => {const hasFlyout=key==='catalog'; return <span className={`nav-item ${hasFlyout?'has-flyout':''}`} onMouseEnter={hasFlyout?openMega:undefined} onMouseLeave={hasFlyout?scheduleMegaClose:undefined} key={key}><Link href={href}>{label}</Link></span>;})}
      </nav>

      {storefront&&<div className={`nav-mega ${megaOpen?'is-open':''}`} onMouseEnter={openMega} onMouseLeave={scheduleMegaClose} aria-label="Categorías de la colección">
        <div className="nav-mega-links"><Link href="/catalogo">Novedades</Link><Link href="/catalogo">Ofertas y descuentos</Link><Link href="/catalogo">Ver toda la colección</Link></div>
        <div className="nav-mega-categories">{megaCategories.map(category=><Link className="nav-mega-category" key={category.name} href={`/catalogo?categoria=${encodeURIComponent(category.name)}`}><span className="nav-mega-category-image"><Image src={category.image} fill sizes="72px" alt=""/></span><span>{category.name}</span></Link>)}</div>
      </div>}

      <div className="header-actions">
        <LocaleSwitcher/>
        <Link className="search-trigger" href="/catalogo" aria-label="Buscar"><Search size={22} strokeWidth={1.35}/></Link>
        <AccountTrigger/>
        <CartDrawer/>
        <Dialog.Root>
          <Dialog.Trigger className="mobile-menu-trigger" aria-label={t('menu')}>
            <Menu size={23} strokeWidth={1.4}/>
          </Dialog.Trigger>
          <Dialog.Portal>
            <Dialog.Overlay className="mobile-menu-overlay"/>
            <Dialog.Content className="mobile-menu-panel">
              <div className="mobile-menu-head">
                <Dialog.Title>Ascencio Perú</Dialog.Title>
                <Dialog.Close aria-label={t('close')}><X size={24} strokeWidth={1.2}/></Dialog.Close>
              </div>
              <Dialog.Close asChild>
                <Link className="mobile-menu-search" href="/catalogo">
                  <span>{locale==='es'?'Buscar productos':'Search products'}</span>
                  <Search size={22} strokeWidth={1.35}/>
                </Link>
              </Dialog.Close>
              <nav aria-label={t('menu')}>
                {activeLinks.map(([key, href, label]) => (
                  <Dialog.Close asChild key={key}>
                    <Link href={href}><span>{label}</span><ChevronRight size={18} strokeWidth={1.25}/></Link>
                  </Dialog.Close>
                ))}
              </nav>
              <div className="mobile-menu-footer">
                <Dialog.Close asChild><Link href="/contacto">{locale==='es'?'Atención personalizada':'Personal assistance'}</Link></Dialog.Close>
                <p>Huancayo · Perú</p>
              </div>
            </Dialog.Content>
          </Dialog.Portal>
        </Dialog.Root>
      </div>
    </header>
  </>
  );
}
