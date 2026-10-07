'use client';

import {useState,type FormEvent} from 'react';
import {backendBrowserURL} from '@/lib/backend';

export function SocialEmailModal({initialEmail,csrf,onComplete}:{initialEmail:string;csrf:string;onComplete:()=>void}) {
  const [email,setEmail]=useState(initialEmail);
  const [code,setCode]=useState('');
  const [sent,setSent]=useState(false);
  const [busy,setBusy]=useState(false);
  const [error,setError]=useState('');
  async function submit(event:FormEvent) {
    event.preventDefault();setBusy(true);setError('');
    try {
      const response=await fetch(backendBrowserURL(sent?'/auth/social-confirm':'/auth/social-email'),{method:'POST',credentials:'include',headers:{'Content-Type':'application/json'},body:JSON.stringify(sent?{code,csrf}:{email,csrf})});
      const data=await response.json();if(!response.ok) throw new Error(data.error || 'No se pudo verificar el correo.');
      if(sent) onComplete();else setSent(true);
    } catch(cause) {setError(cause instanceof Error?cause.message:'No pudimos conectar. Inténtalo de nuevo.');}
    finally {setBusy(false);}
  }
  async function cancel() {
    setBusy(true);
    try {const response=await fetch(backendBrowserURL('/auth/social-cancel'),{method:'POST',credentials:'include',headers:{'X-CSRF-Token':csrf}});if(!response.ok)throw new Error('No se pudo cancelar. Recarga la página.');onComplete();}
    catch(cause){setError(cause instanceof Error?cause.message:'No pudimos conectar.');}finally{setBusy(false);}
  }
  return <div className="login-modal-root" role="dialog" aria-modal="true" aria-labelledby="social-email-title">
    <div className="login-modal-backdrop"/>
    <div className="login-modal-card">
      <h2 className="login-modal-title" id="social-email-title">Confirma tu correo</h2>
      <p className="login-modal-subtitle">Tu red social no confirmó el correo. Verifícalo para usar tu cuenta existente, sin crear otra.</p>
      <form onSubmit={submit}>
        <label className="login-modal-label">Correo electrónico<span className="login-modal-input"><input type="email" value={email} onChange={e=>setEmail(e.target.value)} autoComplete="email" required maxLength={180} readOnly={sent}/></span></label>
        {sent?<label className="login-modal-label">Código de 6 dígitos<span className="login-modal-input"><input autoComplete="one-time-code" inputMode="numeric" pattern="[0-9]{6}" value={code} onChange={e=>setCode(e.target.value.replace(/\D/g,'').slice(0,6))} required/></span></label>:null}
        {sent?<p className="login-modal-notice" role="status">Revisa tu correo. El código expira en 10 minutos.</p>:null}
        {error?<p className="login-modal-error" role="alert">{error}</p>:null}
        <button className="login-modal-submit" type="submit" disabled={busy}>{busy?'Procesando…':sent?'Verificar y continuar':'Enviar código'}</button>
        {sent?<button className="login-modal-link" type="button" onClick={()=>{setSent(false);setCode('');}} disabled={busy}>Cambiar correo o reenviar código</button>:null}
        <button className="login-modal-link" type="button" onClick={cancel} disabled={busy}>Cancelar acceso social</button>
      </form>
    </div>
  </div>;
}
