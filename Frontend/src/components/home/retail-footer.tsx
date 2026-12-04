'use client';

import {Mail, MapPin, Phone} from 'lucide-react';
import Image from 'next/image';
import {useLocale} from 'next-intl';
import {Link} from '@/i18n/navigation';
import {showroomCopy} from '@/lib/showroom';
import './retail-footer.css';

const copy:Record<string,{contact:string;info:string;about:string;story:string;claims:string}>={
  es:{contact:'Contacto',info:'Información',about:'Acerca de nosotros',story:'Nuestra historia',claims:'Libro de reclamaciones'},
  en:{contact:'Contact',info:'Information',about:'About us',story:'Our story',claims:'Complaints book'},
  it:{contact:'Contatti',info:'Informazioni',about:'Chi siamo',story:'La nostra storia',claims:'Registro reclami'},
  fr:{contact:'Contact',info:'Informations',about:'À propos de nous',story:'Notre histoire',claims:'Registre des réclamations'},
  pl:{contact:'Kontakt',info:'Informacje',about:'O nas',story:'Nasza historia',claims:'Księga reklamacji'}
};

export function RetailFooter(){
  const locale=useLocale();
  const t=copy[locale]??copy.en;
  return <footer className="retail-footer retail-footer-branded">
    <Link href="/" className="retail-footer-brand">
      <Image src="/brand/ascencio-marfil.webp" width={760} height={347} sizes="(max-width: 640px) 180px, 235px" alt="Ascencio Perú"/>
    </Link>
    <div>
      <h2>{t.contact}</h2>
      <a href="tel:+51972842875"><Phone size={15} aria-hidden="true"/>+51 972 842 875</a>
      <a href="mailto:contacto@ascencioperu.com"><Mail size={15} aria-hidden="true"/>contacto@ascencioperu.com</a>
      <a href="https://maps.app.goo.gl/V1hDRdrLNnVqdEWA6" target="_blank" rel="noreferrer">
        <MapPin size={15} aria-hidden="true"/>Huancayo, Perú
      </a>
    </div>
    <div>
      <h2>{t.info}</h2>
      <Link href="/acerca-de-nosotros">{t.about}</Link>
      <Link href="/historia">{t.story}</Link>
      <Link href="/blog">{showroomCopy(locale).journal}</Link>
      <Link href="/libro-reclamaciones">{t.claims}</Link>
    </div>
    <nav className="retail-legal-links" aria-label={locale==='es'?'Información legal':'Legal information'}><Link href="/terminos">{locale==='es'?'Términos y condiciones':'Terms and conditions'}</Link><Link href="/politica-privacidad">{locale==='es'?'Política de privacidad':'Privacy policy'}</Link><Link href="/politica-cookies">{locale==='es'?'Política de cookies':'Cookie policy'}</Link></nav>
    <p className="retail-copyright">© 2026 Ascencio Perú · Marca registrada</p>
  </footer>;
}
