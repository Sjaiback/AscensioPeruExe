/* eslint-disable @next/next/no-img-element */
'use client';

import {ArrowLeft, Check, LoaderCircle, MapPin, Search, ShieldCheck} from 'lucide-react';
import Link from 'next/link';
import {FormEvent, useEffect, useMemo, useRef, useState} from 'react';
import {useCart} from './cart-provider';
import {DraggableMap} from './draggable-map';
import {useLocale} from 'next-intl';
import {useRouter} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';

type Session = {csrf:string; customer?:{name:string;email:string;phone:string;documentNumber:string;documentType:string;city:string;address:string;profileComplete:boolean}};
type Hit = {label:string; region:string; city:string; address:string; lat:string; lon:string; postcode?:string};

export function CheckoutExperience() {
  const {items, subtotal, clear} = useCart();
  const locale = useLocale();
  const router = useRouter();
  const [session,setSession] = useState<Session|null>(null);
  const [verified,setVerified] = useState(false);
  const [doc,setDoc] = useState('');
  const [docType,setDocType] = useState('DNI');
  const [docBusy,setDocBusy] = useState(false);
  const [docMessage,setDocMessage] = useState('');
  const [buyerName,setBuyerName] = useState('');
  const [email,setEmail] = useState('');
  const [phone,setPhone] = useState('');
  const [query,setQuery] = useState('');
  const [hits,setHits] = useState<Hit[]>([]);
  const [addressBusy,setAddressBusy] = useState(false);
  const [selected,setSelected] = useState<Hit|null>(null);
  const [region,setRegion] = useState('');
  const [city,setCity] = useState('');
  const [address,setAddress] = useState('');
  const [error,setError] = useState('');
  const [placing,setPlacing] = useState(false);
  const formRef = useRef<HTMLFormElement>(null);
  const checkoutKey = useRef('');

  useEffect(()=>{
    checkoutKey.current=crypto.randomUUID();
    fetch(backendBrowserURL('/session'),{credentials:'include'}).then(r=>r.json()).then((data:Session)=>{
      setSession(data);
      if(data.customer){const c=data.customer;setBuyerName(c.name);setEmail(c.email);setPhone(c.phone);setDoc(c.documentNumber);setDocType(c.documentType||'DNI');setCity(c.city);setAddress(c.address);if(c.profileComplete)setVerified(true);}
    }).catch(()=>setSession({csrf:''}));
  },[]);
  const money = useMemo(()=>new Intl.NumberFormat('es-PE',{style:'currency',currency:'PEN'}),[]);

  async function lookupDoc() {
    if(!session || docType!=='DNI' || !/^\d{8}$/.test(doc)) {setDocMessage('La consulta automática solo admite DNI de 8 dígitos. Para otro documento usa la entrada manual.');return;}
    setDocBusy(true); setDocMessage('');
    try {
      const r=await fetch(`/backend-integrations/api/document?number=${encodeURIComponent(doc)}&csrf=${encodeURIComponent(session.csrf)}`,{credentials:'include'});
      const p=await r.json();
      if(!r.ok) throw new Error(p.error==='no_configurado'?'La consulta DNI/RUC no está configurada.':'No encontramos ese documento.');
      setDoc(p.number||doc); 
      if(p.name) setBuyerName(p.name);
      if(p.email) setEmail(p.email);
      if(p.phone) setPhone(p.phone);
      if(p.address){setAddress(p.address);setQuery(p.address);}
      setVerified(true); setDocMessage('Documento validado correctamente');
    } catch(e) { setDocMessage(e instanceof Error?e.message:'No se pudo validar el documento.'); }
    finally { setDocBusy(false); }
  }
  async function searchAddress(event:FormEvent) {
    event.preventDefault(); if(!session||query.trim().length<4)return; setAddressBusy(true);
    try { const r=await fetch(`/backend-integrations/api/address?q=${encodeURIComponent(query)}&csrf=${encodeURIComponent(session.csrf)}`,{credentials:'include'}); const p=await r.json(); setHits(Array.isArray(p.hits)?p.hits:[]); }
    catch { setHits([]); } finally { setAddressBusy(false); }
  }
  function choose(hit:Hit){setSelected(hit);setHits([]);setQuery(hit.label);setRegion(hit.region);setCity(hit.city);setAddress(hit.address||hit.label);}
  function moveMarker(lat:number,lon:number){setSelected(current=>current?{...current,lat:String(lat),lon:String(lon)}:current);}
  async function submit(event:FormEvent<HTMLFormElement>){
    if(items.length===0){event.preventDefault();setError('Añade al menos una pieza antes de continuar.');return;}
    if(!session?.csrf){event.preventDefault();setError('La sesión segura aún está cargando.');return;}
    event.preventDefault();
    if(placing)return;
    if(!event.currentTarget.reportValidity())return;
    const form = event.currentTarget;
    const data = new FormData(form);
    const payload = {
      checkoutKey: checkoutKey.current,
      items: items.map(item=>({slug:item.product.slug,quantity:item.quantity,color:item.color,size:item.size})),
      documentType: docType,
      buyerName: String(data.get('buyer_name') ?? ''),
      buyerEmail: String(data.get('buyer_email') ?? ''),
      buyerPhone: String(data.get('buyer_phone') ?? ''),
      documentNumber: String(data.get('document_number') ?? ''),
      region: String(data.get('region') ?? ''),
      city: String(data.get('city') ?? ''),
      address: String(data.get('address') ?? ''),
      shippingAgency: String(data.get('shipping_agency') ?? ''),
      paymentMethod: String(data.get('payment_method') ?? ''),
      customerNotes: String(data.get('customer_notes') ?? ''),
      acceptTerms: true,
      csrf: session.csrf
    };
    setPlacing(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/checkout'),{method:'POST',credentials:'include',headers:{'Content-Type':'application/json'},body:JSON.stringify(payload)});
      const result = await response.json().catch(()=>({}));
      if(!response.ok||!result.ok){throw new Error(result.error??'No se pudo registrar el pedido. Inténtalo nuevamente.');}
      clear();
      router.push('/pedido-confirmacion');
    } catch(cause){ setError(cause instanceof Error?cause.message:'No se pudo registrar el pedido.'); setPlacing(false); }
  }
  const summary=<aside className="checkout-summary"><h2>Tu selección</h2><div className="summary-lines">{items.map(item=><div className="summary-line" key={`${item.product.slug}-${item.color}-${item.size}`}><img src={item.product.image} alt=""/><div><strong>{item.product.name}</strong><span>{item.quantity} · {item.color}</span></div><b>{money.format(item.product.price*item.quantity)}</b></div>)}</div><div className="summary-total"><span>Subtotal</span><strong>{money.format(subtotal)}</strong></div><p className="summary-note">El costo de envío se confirma según destino y agencia. No hay pasarela automática: coordinaremos el pago contigo.</p></aside>;
  if(!session)return <main className="checkout-page"><div className="checkout-loading"><LoaderCircle className="spin"/>Preparando tu pedido…</div></main>;
  if(!verified)return <main className="checkout-page"><div className="checkout-shell"><Link className="checkout-back" href={`/${locale}/catalogo`}><ArrowLeft size={15}/>Volver a la colección</Link><header className="checkout-heading"><h1>Empecemos por tu documento.</h1></header><div className="checkout-grid checkout-gate-grid"><section className="checkout-card checkout-gate"><h2>Tu documento personal</h2><label>Tipo de documento<select value={docType} onChange={e=>setDocType(e.target.value)}><option value="DNI">DNI</option><option value="CE">Carné de extranjería</option><option value="PASAPORTE">Pasaporte</option><option value="OTRO">Otro documento personal</option></select></label><label>DNI / documento personal<span className="inline-field"><input value={doc} onChange={e=>setDoc(e.target.value)} onKeyDown={e=>{if(e.key==='Enter'){e.preventDefault();void lookupDoc();}}} placeholder="Ej. 20123456" inputMode="numeric" autoFocus/><button type="button" onClick={lookupDoc} disabled={docBusy}>{docBusy?<LoaderCircle className="spin" size={16}/>:<Search size={16}/>}Validar</button></span></label>{docMessage&&<p className={docMessage.includes('validado')?'field-ok':'field-help'}>{docMessage}</p>}<button type="button" className="solid-action" style={{marginTop:20}} onClick={()=>{if(docType==='DNI'?/^\d{8}$/.test(doc.trim()):/^[a-zA-Z0-9-]{4,30}$/.test(doc.trim()))setVerified(true);else setDocMessage('Revisa tu documento antes de continuar.');}}>Completar mis datos manualmente</button><p className="field-help">Si la consulta no está disponible, puedes ingresar tus datos. Los clientes empresariales se atienden por cotización.</p><div className="checkout-gate-secure"><ShieldCheck size={17}/><span>Conexión protegida · Consulta en tiempo real</span></div></section>{summary}</div></div></main>;
  return <main className="checkout-page"><div className="checkout-shell"><Link className="checkout-back" href={`/${locale}/catalogo`}><ArrowLeft size={15}/>Volver a la colección</Link><header className="checkout-heading"><h1>Completa tu pedido.</h1></header><div className="checkout-grid"><form className="checkout-form" ref={formRef} onSubmit={submit} noValidate><input type="hidden" name="csrf" value={session.csrf}/><input type="hidden" name="country" value="PE"/><section className="checkout-card"><div className="checkout-card-title"><div><h2>Datos del comprador</h2></div></div><div className="checkout-fields"><label>Nombre completo<input name="buyer_name" value={buyerName} onChange={e=>setBuyerName(e.target.value)} required autoComplete="name"/></label><label>Correo electrónico<input name="buyer_email" type="email" value={email} onChange={e=>setEmail(e.target.value)} readOnly={Boolean(session.customer)} required autoComplete="email"/></label><label>Teléfono / WhatsApp<input name="buyer_phone" value={phone} onChange={e=>setPhone(e.target.value)} required autoComplete="tel"/></label><label>DNI / documento personal<input name="document_number" value={doc} onChange={e=>setDoc(e.target.value)} maxLength={30} required/></label></div></section><section className="checkout-card"><div className="checkout-card-title"><div><h2>Dirección de entrega</h2></div></div><label>Buscar dirección<span className="inline-field"><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Av. Arequipa 123, Lima"/><button type="button" onClick={searchAddress} disabled={addressBusy}>{addressBusy?<LoaderCircle className="spin" size={15}/>:<MapPin size={15}/>}Buscar</button></span></label>{hits.length>0&&<div className="address-hits">{hits.map((hit,i)=><button type="button" key={`${hit.lat}-${i}`} onClick={()=>choose(hit)}><MapPin size={14}/><span>{hit.label}</span></button>)}</div>}<div className="checkout-fields address-fields"><label>Región<input name="region" value={region} onChange={e=>setRegion(e.target.value)} required/></label><label>Ciudad<input name="city" value={city} onChange={e=>setCity(e.target.value)} required/></label><label className="full-field">Dirección exacta<input name="address" value={address} onChange={e=>setAddress(e.target.value)} required/></label></div>{selected&&<div className="map-preview"><DraggableMap lat={Number(selected.lat)} lon={Number(selected.lon)} onPositionChange={moveMarker}/><a href={`https://www.openstreetmap.org/?mlat=${selected.lat}&mlon=${selected.lon}#map=16/${selected.lat}/${selected.lon}`} target="_blank" rel="noreferrer">Abrir mapa completo ↗</a></div>}</section><section className="checkout-card"><div className="checkout-card-title"><span>03</span><div><h2>Envío y pago</h2><p>El equipo del taller coordinará contigo.</p></div></div><div className="checkout-fields"><label>Agencia de envío<select name="shipping_agency" defaultValue="Shalom" required><option>Shalom</option><option>Olva Courier</option></select></label><label>Método de pago<select name="payment_method" defaultValue="yape" required><option value="yape">Yape / Plin</option><option value="transferencia">Transferencia bancaria nacional</option><option value="tarjeta">Tarjeta / link de pago manual</option></select></label><label className="full-field">Notas para el taller<textarea name="customer_notes" rows={3} placeholder="Referencia, horario preferido…"/></label></div></section>{error&&<p className="checkout-error">{error}</p>}<button className="solid-action checkout-submit" type="submit" disabled={placing}>{placing?<LoaderCircle className="spin" size={17}/>:<Check size={17}/>}Registrar pedido</button><p className="checkout-privacy"><ShieldCheck size={15}/>Al continuar aceptas los términos de compra y privacidad.</p></form>{summary}</div></div></main>;
}
