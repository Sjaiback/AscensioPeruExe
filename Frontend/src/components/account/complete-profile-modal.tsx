'use client';

import {useState, type FormEvent} from 'react';
import {backendBrowserURL} from '@/lib/backend';

import {customerCountries as countries} from '@/lib/customer-countries';

export type CustomerProfile = {name:string;email:string;firstName?:string;lastName?:string;documentType?:string;documentNumber?:string;country?:string;phone?:string;city?:string;address?:string;profileComplete?:boolean};

export function CompleteProfileModal({customer,csrf,onComplete}:{customer:CustomerProfile;csrf:string;onComplete:()=>void}) {
  const [firstName,setFirstName]=useState(customer.firstName || customer.name || '');
  const [lastName,setLastName]=useState(customer.lastName || '');
  const [documentType,setDocumentType]=useState(customer.documentType || 'DNI');
  const [documentNumber,setDocumentNumber]=useState(customer.documentNumber || '');
  const [country,setCountry]=useState(customer.country || 'PE');
  const [phone,setPhone]=useState(customer.phone || '');
  const [city,setCity]=useState(customer.city || '');
  const [error,setError]=useState('');
  const [busy,setBusy]=useState(false);

  async function submit(event:FormEvent) {
    event.preventDefault();setBusy(true);setError('');
    try {
      const response=await fetch(backendBrowserURL('/auth/profile'),{method:'POST',credentials:'include',headers:{'Content-Type':'application/json'},body:JSON.stringify({firstName,lastName,documentType,documentNumber,country,phone,city,csrf})});
      const data=await response.json();if(!response.ok) throw new Error(data.error || 'No se pudieron guardar tus datos.');
      onComplete();
    } catch(cause) { setError(cause instanceof Error ? cause.message : 'No pudimos conectar. Inténtalo de nuevo.'); }
    finally { setBusy(false); }
  }

  return <div className="login-modal-root" role="dialog" aria-modal="true" aria-labelledby="complete-profile-title">
    <div className="login-modal-backdrop"/>
    <div className="login-modal-card">
      <h2 className="login-modal-title" id="complete-profile-title">Completa tu perfil</h2>
      <p className="login-modal-subtitle">Ya tenemos tu correo: {customer.email}. Confirma tus nombres y completa los datos que tu red social no comparte.</p>
      <form onSubmit={submit}>
        <label className="login-modal-label">Nombres<span className="login-modal-input"><input autoFocus autoComplete="given-name" value={firstName} onChange={e=>setFirstName(e.target.value)} required maxLength={100}/></span></label>
        <label className="login-modal-label">Apellidos<span className="login-modal-input"><input autoComplete="family-name" value={lastName} onChange={e=>setLastName(e.target.value)} required maxLength={100}/></span></label>
        <label className="login-modal-label">País<span className="login-modal-input"><select className="login-modal-select" autoComplete="country" value={country} onChange={e=>setCountry(e.target.value)} required><option value="">Selecciona tu país</option>{country && !countries.some(([code])=>code===country)?<option value={country}>{country}</option>:null}{countries.map(([code,name])=><option key={code} value={code}>{name}</option>)}</select></span></label>
        <label className="login-modal-label">Documento personal<span className="login-modal-doc"><select className="login-modal-select login-modal-doc-type" value={documentType} onChange={e=>{setDocumentType(e.target.value);setDocumentNumber('');}}><option>DNI</option><option value="CE">CE</option><option value="PASAPORTE">Pasaporte</option><option value="OTRO">Otro</option></select><input value={documentNumber} onChange={e=>setDocumentNumber(e.target.value)} required maxLength={documentType==='DNI'?8:30} inputMode={documentType==='DNI'?'numeric':'text'} placeholder={documentType==='DNI'?'8 dígitos':'Número'}/></span></label>
        <label className="login-modal-label">Teléfono (opcional)<span className="login-modal-input"><input type="tel" autoComplete="tel" value={phone} onChange={e=>setPhone(e.target.value)} maxLength={60}/></span></label>
        <label className="login-modal-label">Ciudad (opcional)<span className="login-modal-input"><input autoComplete="address-level2" value={city} onChange={e=>setCity(e.target.value)} maxLength={120}/></span></label>
        {error?<p className="login-modal-error" role="alert">{error}</p>:null}
        <button className="login-modal-submit" type="submit" disabled={busy}>{busy?'Guardando…':'Guardar y continuar'}</button>
      </form>
    </div>
  </div>;
}
