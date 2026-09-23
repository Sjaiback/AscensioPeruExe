'use client';

import * as Dialog from '@radix-ui/react-dialog';
import Image from 'next/image';
import {ChevronRight, Menu, Search, X} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {useEffect, useState} from 'react';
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

export function SiteHeader({storefront = true}:{storefront?: boolean}) {
  const t = useTranslations('Navigation');
  const locale=useLocale();
  const pathname=usePathname();
  const isHome=pathname==='/';
  const storeLabels:Record<string,string[]>={es:['Inicio','Mujer','Bebé & hogar','Colecciones','Nuestras fibras','Nuestra historia','Sostenibilidad'],en:['Home','Women','Baby & home','Collections','Our fibres','Our story','Sustainability'],it:['Home','Donna','Bebè & casa','Collezioni','Le nostre fibre','La nostra storia','Sostenibilità'],fr:['Accueil','Femme','Bébé & maison','Collections','Nos fibres','Notre histoire','Durabilité'],pl:['Start','Kobiety','Dziecko i dom','Kolekcje','Nasze włókna','Nasza historia','Zrównoważenie']};
  const labels=storeLabels[locale]??storeLabels.en;
  const storefrontLinks=[['home','/',labels[0]],['women','/catalogo',labels[1]],['homeware','/catalogo',labels[2]],['collections','/catalogo',labels[3]],['fibres','/oficio',labels[4]],['story','/historia',labels[5]]] as const;
  const activeLinks=storefront?storefrontLinks:links.map(([key,href])=>[key,href,t(key)] as const);
  const [compact, setCompact] = useState(false);

  useEffect(() => {
    const onScroll = () => setCompact(window.scrollY > 48);
    onScroll();
    window.addEventListener('scroll', onScroll, {passive: true});
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  return (<>
    {storefront&&<div className="global-notice">{locale==='es'?'Envío gratuito en Perú desde S/ 350':'Complimentary shipping in Peru from S/ 350'}</div>}
    <header className={`site-header ${storefront ? 'is-storefront' : ''} ${isHome ? 'is-home' : ''} ${compact ? 'is-compact' : ''}`}>
      <Link className="brand-lockup" href="/" aria-label="Ascencio Perú — Inicio">
        <Image src="/brand/ascencio-horizontal.png" width={230} height={104} alt="Ascencio Perú" priority/>
      </Link>

      <nav className="desktop-navigation" aria-label="Navegación principal">
        {activeLinks.map(([key, href, label]) => <span className={`nav-item ${key==='women'||key==='homeware'||key==='collections'?'has-flyout':''}`} key={key}><Link href={href}>{label}</Link></span>)}
      </nav>

      {storefront&&<div className="nav-mega" aria-label="Colecciones Ascencio">
        <div className="nav-mega-links"><p>Explorar</p><Link href="/catalogo">Ruanas y ponchos</Link><Link href="/catalogo">Sweaters de alpaca</Link><Link href="/catalogo">Accesorios</Link><Link href="/catalogo">Ediciones privadas</Link></div>
        <figure><Image src="/media/source-05.webp" fill sizes="340px" alt="Colección Ascencio Perú"/></figure>
        <div className="nav-mega-story"><p>Fibra con origen</p><strong>Cuatro generaciones tejiendo en Huancayo.</strong><Link href="/historia">Conoce nuestra historia</Link></div>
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
