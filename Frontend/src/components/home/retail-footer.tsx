'use client';

import {Instagram, Linkedin, Mail, MapPin, Phone} from 'lucide-react';
import Image from 'next/image';
import {useLocale} from 'next-intl';
import {Link} from '@/i18n/navigation';
import {showroomCopy} from '@/lib/showroom';

const copy:Record<string,{contact:string;info:string;private:string;story:string;claims:string;join:string;email:string;subscribe:string;news:string}>={
  es:{contact:'Contacto',info:'Información',private:'Atención privada',story:'Nuestra historia',claims:'Libro de reclamaciones',join:'Únete a Ascencio',email:'Tu correo electrónico',subscribe:'Suscribirme',news:'Conoce primero las nuevas ediciones.'},
  en:{contact:'Contact',info:'Information',private:'Private assistance',story:'Our story',claims:'Complaints book',join:'Join Ascencio',email:'Your email address',subscribe:'Subscribe',news:'Discover new editions first.'},
  it:{contact:'Contatti',info:'Informazioni',private:'Assistenza privata',story:'La nostra storia',claims:'Registro reclami',join:'Unisciti ad Ascencio',email:'La tua email',subscribe:'Iscriviti',news:'Scopri per primo le nuove edizioni.'},
  fr:{contact:'Contact',info:'Informations',private:'Service privé',story:'Notre histoire',claims:'Registre des réclamations',join:'Rejoignez Ascencio',email:'Votre adresse e-mail',subscribe:"S’inscrire",news:'Découvrez nos nouvelles éditions en premier.'},
  pl:{contact:'Kontakt',info:'Informacje',private:'Obsługa prywatna',story:'Nasza historia',claims:'Księga reklamacji',join:'Dołącz do Ascencio',email:'Twój adres e-mail',subscribe:'Zapisz się',news:'Poznaj nowe edycje jako pierwszy.'}
};

export function RetailFooter({story = false}: {story?: boolean} = {}){
  const locale=useLocale();
  const t=copy[locale]??copy.en;
  return <footer className={story ? 'retail-footer story-footer' : 'retail-footer'}>
    {story && <div className="story-footer-brand">
      <Link href="/">
        <Image src="/brand/ascencio-horizontal.png" width={230} height={104} alt="Ascencio Perú"/>
      </Link>
    </div>}
    <div><h2>{t.contact}</h2><p><Phone size={13}/>+51 972 842 875</p><p><Mail size={13}/>contacto@ascencioperu.com</p><p><MapPin size={13}/>Huancayo, Perú</p></div>
    <div><h2>{t.info}</h2><Link href="/contacto">{t.private}</Link><Link href="/historia">{t.story}</Link><Link href="/blog">{showroomCopy(locale).journal}</Link><Link href="/libro-reclamaciones">{t.claims}</Link></div>
    <div><h2>Social</h2><p className="retail-social"><Instagram/><Linkedin/></p></div>
    <div><h2>{t.private}</h2><Link href="/contacto">{t.contact}</Link><a href="mailto:contacto@ascencioperu.com">contacto@ascencioperu.com</a></div>
    <nav className="retail-legal-links" aria-label={locale==='es'?'Información legal':'Legal information'}><Link href="/terminos">{locale==='es'?'Términos y condiciones':'Terms and conditions'}</Link><Link href="/politica-privacidad">{locale==='es'?'Política de privacidad':'Privacy policy'}</Link><Link href="/politica-cookies">{locale==='es'?'Política de cookies':'Cookie policy'}</Link></nav>
    <p className="retail-copyright">© 2026 Ascencio Perú · Marca registrada</p>
  </footer>;
}
