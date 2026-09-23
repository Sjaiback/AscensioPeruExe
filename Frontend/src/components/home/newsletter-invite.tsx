'use client';

import {ArrowRight, X} from 'lucide-react';
import {useEffect, useState} from 'react';

export function NewsletterInvite(){
  const [open,setOpen]=useState(false);
  useEffect(()=>{const timer=window.setTimeout(()=>setOpen(true),3000);return()=>window.clearTimeout(timer);},[]);
  if(!open)return null;
  return <aside className="newsletter-invite" role="dialog" aria-labelledby="newsletter-invite-title">
    <button className="newsletter-close" onClick={()=>setOpen(false)} aria-label="Cerrar"><X size={20}/></button>
    <p>Casa Ascencio</p>
    <h2 id="newsletter-invite-title">Suscríbete</h2>
    <span>Recibe primero nuevas colecciones, historias del taller y ediciones privadas.</span>
    <form onSubmit={event=>event.preventDefault()}>
      <label className="sr-only" htmlFor="home-newsletter">Correo electrónico</label>
      <input id="home-newsletter" type="email" placeholder="Tu correo electrónico" required/>
      <button aria-label="Suscribirme"><ArrowRight size={18}/></button>
    </form>
    <small>Al registrarte aceptas nuestra política de privacidad.</small>
  </aside>;
}
