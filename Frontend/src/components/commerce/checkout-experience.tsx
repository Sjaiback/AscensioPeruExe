/* eslint-disable @next/next/no-img-element */
'use client';

import {ArrowLeft, ArrowRight, Check, CreditCard, Info, LoaderCircle, Minus, Plus, ShoppingBag, ShoppingCart, Smartphone, Store, Trash2, Truck, UserRound, UsersRound, Wallet} from 'lucide-react';
import Link from 'next/link';
import {FormEvent, useCallback, useEffect, useMemo, useRef, useState} from 'react';
import {useLocale} from 'next-intl';
import {useRouter} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';
import {RetailFooter} from '@/components/home/retail-footer';
import {cartItemKey, useCart} from './cart-provider';
import {DeliveryAddresses,emptyAddress,type DeliveryAddress} from './delivery-addresses';
import './checkout.css';

type Session = {csrf:string;customer?:{name:string;email:string;phone:string;documentNumber:string;documentType:string;city:string;address:string}};
type PaymentMethod = 'yape'|'transferencia';
const steps = [{label:'Carrito de compras',Icon:ShoppingCart},{label:'Datos personales',Icon:UserRound},{label:'Tipo de entrega',Icon:Truck},{label:'Método de pago',Icon:CreditCard}];

export function CheckoutExperience() {
  const {items,subtotal,clear,remove,changeQuantity,remainingFor,stockFor}=useCart();
  const locale=useLocale();const router=useRouter();
  const formRef=useRef<HTMLFormElement>(null), checkoutKey=useRef(''), inFlight=useRef(false);
  const [session,setSession]=useState<Session|null>(null),[sessionFailed,setSessionFailed]=useState(false);
  const [step,setStep]=useState(0),[reached,setReached]=useState(0),[placing,setPlacing]=useState(false),[error,setError]=useState('');
  const [buyerName,setBuyerName]=useState(''),[email,setEmail]=useState(''),[phone,setPhone]=useState('');
  const [doc,setDoc]=useState(''),[docType,setDocType]=useState('DNI');
  const [recipient,setRecipient]=useState<'self'|'other'>('other');
  const [delivery,setDelivery]=useState<'pickup'|'delivery'>('delivery');
  const [deliveryAddress,setDeliveryAddress]=useState<DeliveryAddress|null>({...emptyAddress});
  const [payment,setPayment]=useState<PaymentMethod>('yape'),[terms,setTerms]=useState(false);
  const money=useMemo(()=>new Intl.NumberFormat('es-PE',{style:'currency',currency:'PEN'}),[]);
  const homeShipping=subtotal>=350?0:20;
  const shipping=delivery==='pickup'?0:homeShipping;
  const handleAddressChange=useCallback((value:DeliveryAddress|null)=>{setDeliveryAddress(value);setError('');},[]);

  useEffect(()=>{
    let active=true;checkoutKey.current=crypto.randomUUID();
    fetch(backendBrowserURL('/session'),{credentials:'include'}).then(async r=>{if(!r.ok)throw Error('session');return r.json() as Promise<Session>;}).then(data=>{
      if(!active)return;if(!data.csrf)throw Error('session');setSession(data);
      if(data.customer){setRecipient('self');setEmail(data.customer.email);}
    }).catch(()=>{if(active)setSessionFailed(true);});
    return()=>{active=false;};
  },[]);

  function goTo(next:number){setStep(next);setError('');}
  function validate(target:number){
    if(target===2&&delivery==='delivery'&&!deliveryAddress){setStep(2);setError('Selecciona una dirección de entrega.');return false;}
    const controls=formRef.current?.querySelectorAll<HTMLInputElement|HTMLSelectElement|HTMLTextAreaElement>(`[data-checkout-step="${target}"] input,[data-checkout-step="${target}"] select,[data-checkout-step="${target}"] textarea`);
    for(const control of controls??[]){if(!control.disabled&&!control.checkValidity()){setStep(target);requestAnimationFrame(()=>control.reportValidity());return false;}}
    if(target===2&&delivery==='delivery'&&session?.customer&&!deliveryAddress?.id){setStep(2);setError('Guarda la dirección para continuar.');return false;}
    return true;
  }
  function validStock(){
    const totals=new Map<string,number>();
    for(const item of items)totals.set(item.product.slug,(totals.get(item.product.slug)??0)+item.quantity);
    const invalid=items.find(item=>(totals.get(item.product.slug)??0)>stockFor(item.product));
    if(invalid){setError(`Solo quedan ${stockFor(invalid.product)} unidades de ${invalid.product.name}. Ajusta la cantidad para continuar.`);setStep(0);return false;}
    return true;
  }
  function nextStep(){if(!validStock())return;if(!items.length){setError('Añade una prenda para continuar.');return;}if(validate(step)){setReached(Math.max(reached,step+1));goTo(step+1);}}
  async function submit(event:FormEvent<HTMLFormElement>){
    event.preventDefault();if(inFlight.current)return;
    if(step<3){nextStep();return;}
    if(!validStock())return;
    if(!session?.csrf){setError('Recarga la página para volver a preparar tu sesión.');return;}
    if(!items.length){setError('Tu carrito está vacío.');return;}
    for(let index=1;index<=3;index++)if(!validate(index))return;
    if(!terms){setError('Acepta los términos de compra para continuar.');return;}
    const account=recipient==='self'?session.customer:undefined;
    const payload={checkoutKey:checkoutKey.current,items:items.map(item=>({slug:item.product.slug,quantity:item.quantity,color:item.color,size:item.size})),recipientType:recipient,documentType:account?.documentType||docType,documentNumber:account?.documentNumber||doc.trim(),buyerName:account?.name||buyerName.trim(),buyerEmail:session.customer?.email||email.trim(),buyerPhone:account?.phone||phone.trim(),deliveryMethod:delivery,addressId:delivery==='delivery'?deliveryAddress?.id:undefined,addressDetails:delivery==='delivery'&&!deliveryAddress?.id?deliveryAddress:undefined,paymentMethod:payment,customerNotes:'',acceptTerms:terms,csrf:session.csrf};
    inFlight.current=true;setPlacing(true);setError('');
    try{
      const response=await fetch(backendBrowserURL('/checkout'),{method:'POST',credentials:'include',headers:{'Content-Type':'application/json'},body:JSON.stringify(payload)});
      const result=await response.json().catch(()=>({}));
      if(!response.ok||!result.ok)throw Error(result.error??'No se pudo registrar el pedido. Inténtalo nuevamente.');
      clear();router.push('/pedido-confirmacion');
    }catch(cause){setError(cause instanceof Error?cause.message:'No se pudo registrar el pedido.');setPlacing(false);inFlight.current=false;}
  }

  return <div className="purchase-page">
    <header className="purchase-header"><Link href={`/${locale}`} aria-label="Ascencio Perú, inicio"><img src="/brand/ascencio-horizontal.png" alt="Ascencio Perú" width={142} height={62}/></Link><Link className="purchase-continue" href={`/${locale}/catalogo`}><span><ShoppingBag size={19}/></span>SEGUIR COMPRANDO</Link></header>
    <main className="purchase-main">
      {sessionFailed?<div className="purchase-state"><Info size={28}/><h1>No pudimos cargar tu pedido</h1><button className="purchase-primary" onClick={()=>window.location.reload()}>Reintentar</button></div>:!session?<div className="purchase-state" role="status"><LoaderCircle className="spin" size={28}/>Cargando…</div>:!items.length&&!placing?<div className="purchase-state"><ShoppingBag size={34}/><h1>Tu carrito está vacío</h1><Link className="purchase-primary" href={`/${locale}/catalogo`}>Ver colección <ArrowRight size={16}/></Link></div>:<div className="purchase-shell">
        <ol className="purchase-steps" aria-label="Pasos de compra">{steps.map(({label,Icon},index)=><li key={label} className={index===step?'is-current':index<step?'is-complete':''}><button type="button" disabled={index>reached||placing} onClick={()=>goTo(index)} aria-current={index===step?'step':undefined}><span className="purchase-step-icon">{index<step?<Check size={25}/>:<Icon size={26} strokeWidth={1.35}/>}</span><span>{label}</span></button></li>)}</ol>
        <div className="purchase-columns">
          <form id="purchase-form" ref={formRef} onSubmit={submit} noValidate aria-busy={placing}>
            <fieldset hidden={step!==0} data-checkout-step="0" disabled={placing} className="purchase-cart"><legend className="purchase-sr-only">Carrito de compras</legend><div className="purchase-table-wrap"><table><thead><tr><th>Producto</th><th>Precio</th><th>Cantidad</th><th>Total</th><th><span className="purchase-sr-only">Eliminar</span></th></tr></thead><tbody>{items.map(item=><tr key={cartItemKey(item)}><td><div className="purchase-cart-product"><Link href={`/${locale}/catalogo/${item.product.slug}`} tabIndex={-1}><img src={item.product.image} alt={item.product.name} width={78} height={102}/></Link><div><small>ASCENCIO PERÚ</small><Link href={`/${locale}/catalogo/${item.product.slug}`}>{item.product.name}</Link><span>{item.color} · {item.size}</span></div></div></td><td className="purchase-price">{money.format(item.product.price)}</td><td><div className="purchase-quantity"><button type="button" aria-label={`Restar una unidad de ${item.product.name}`} disabled={item.quantity<=1} onClick={()=>changeQuantity(cartItemKey(item),item.quantity-1)}><Minus size={13}/></button><output aria-label={`Cantidad de ${item.product.name}`}>{item.quantity}</output><button type="button" aria-label={`Añadir una unidad de ${item.product.name}`} disabled={remainingFor(item.product)===0} onClick={()=>changeQuantity(cartItemKey(item),item.quantity+1)}><Plus size={13}/></button></div></td><td className="purchase-price purchase-line-total">{money.format(item.product.price*item.quantity)}</td><td><button className="purchase-remove" type="button" aria-label={`Eliminar ${item.product.name}`} onClick={()=>remove(cartItemKey(item))}><Trash2 size={17}/></button></td></tr>)}</tbody></table></div></fieldset>
            <fieldset hidden={step!==1} data-checkout-step="1" disabled={placing} className="purchase-panel"><legend>¿Quién recibe el pedido?</legend>
              <div className="purchase-options" role="radiogroup" aria-label="Persona que recibe"><label className={recipient==='self'?'is-selected':''}><input type="radio" name="recipient_type" value="self" checked={recipient==='self'} disabled={!session.customer} onChange={()=>setRecipient('self')}/><UserRound size={22}/><span>Recibes tú{!session.customer&&<small>Inicia sesión para usar tus datos</small>}</span></label><label className={recipient==='other'?'is-selected':''}><input type="radio" name="recipient_type" value="other" checked={recipient==='other'} onChange={()=>setRecipient('other')}/><UsersRound size={22}/><span>Recibe alguien más</span></label></div>
              {recipient==='self'&&session.customer?<div className="purchase-recipient"><strong>{session.customer.name}</strong><span>{session.customer.email}</span><span>{session.customer.phone}</span><span>{session.customer.documentType||'DNI'}: {session.customer.documentNumber}</span></div>:<div className="purchase-fields">
              <label className="purchase-full">Nombre y apellidos<input name="buyer_name" autoComplete="name" value={buyerName} onChange={e=>setBuyerName(e.target.value)} required minLength={3} maxLength={180}/></label>
              <label>Correo electrónico<input name="buyer_email" type="email" autoComplete="email" value={email} onChange={e=>setEmail(e.target.value)} readOnly={Boolean(session.customer)} required maxLength={180}/></label>
              <label>Celular / WhatsApp<input name="buyer_phone" type="tel" autoComplete="tel" value={phone} onChange={e=>setPhone(e.target.value)} required minLength={6} maxLength={30}/></label>
              <label>Tipo de documento<select name="document_type" value={docType} onChange={e=>setDocType(e.target.value)}><option value="DNI">DNI</option><option value="CE">Carné de extranjería</option><option value="PASAPORTE">Pasaporte</option><option value="OTRO">Otro documento</option></select></label>
              <label>Número de documento<input name="document_number" value={doc} onChange={e=>setDoc(e.target.value)} inputMode={docType==='DNI'?'numeric':'text'} required pattern={docType==='DNI'?'[0-9]{8}':'[a-zA-Z0-9-]{4,30}'} maxLength={docType==='DNI'?8:30}/></label>
            </div>}</fieldset>
            <fieldset hidden={step!==2} data-checkout-step="2" disabled={placing} className="purchase-panel">
              <legend>Tipo de entrega</legend>
              <div className="purchase-options" role="radiogroup" aria-label="Tipo de entrega">
                <label className={delivery==='pickup'?'is-selected':''}><input type="radio" name="delivery_method" value="pickup" checked={delivery==='pickup'} onChange={()=>setDelivery('pickup')}/><Store size={22}/><span>Recojo en tienda<small>Gratis · Huancayo</small></span></label>
                <label className={delivery==='delivery'?'is-selected':''}><input type="radio" name="delivery_method" value="delivery" checked={delivery==='delivery'} onChange={()=>setDelivery('delivery')}/><Truck size={22}/><span>Envío a domicilio<small>{homeShipping===0?'Gratis':money.format(homeShipping)}</small></span></label>
              </div>
              <div hidden={delivery!=='delivery'}>
                <p className="purchase-delivery-note">Envío gratis desde S/ 350 en productos.</p>
                <DeliveryAddresses authenticated={Boolean(session.customer)} csrf={session.csrf} onChange={handleAddressChange} disabled={delivery!=='delivery'||placing}/>
              </div>
              {delivery==='pickup'&&<div className="purchase-recipient"><strong>Taller Ascencio · Huancayo</strong><span>Recoge tu pedido en tienda.</span></div>}
            </fieldset>
            <fieldset hidden={step!==3} data-checkout-step="3" disabled={placing} className="purchase-panel"><legend>Método de pago</legend><div className="purchase-methods" role="radiogroup" aria-label="Método de pago"><label className={payment==='yape'?'is-selected':''}><input type="radio" name="payment_method" value="yape" checked={payment==='yape'} onChange={()=>setPayment('yape')}/><Smartphone size={23}/><span>Yape / Plin</span></label><label className={payment==='transferencia'?'is-selected':''}><input type="radio" name="payment_method" value="transferencia" checked={payment==='transferencia'} onChange={()=>setPayment('transferencia')}/><Wallet size={23}/><span>Transferencia bancaria</span></label><div className="purchase-card-unavailable" aria-disabled="true"><CreditCard size={23}/><span>Tarjeta de débito o crédito<small>Izipay · Próximamente</small></span></div></div><label className="purchase-terms"><input type="checkbox" name="accept_terms" checked={terms} onChange={e=>setTerms(e.target.checked)} required/><span>Acepto los <Link href={`/${locale}/terminos`} target="_blank">términos y condiciones</Link> y la <Link href={`/${locale}/politica-privacidad`} target="_blank">política de privacidad</Link>.</span></label><p className="purchase-pending">El pedido se registra pendiente de pago.</p></fieldset>
            {step>0&&<button className="purchase-back" type="button" onClick={()=>goTo(step-1)} disabled={placing}><ArrowLeft size={14}/>Anterior</button>}
            {error&&<div className="purchase-error" role="alert">{error}</div>}
          </form>
          <aside className="purchase-summary" aria-label="Resumen de la compra"><h1>RESUMEN DE LA COMPRA</h1>{step>0&&<div className="purchase-summary-products">{items.map(item=><div key={cartItemKey(item)}><img src={item.product.image} alt="" width={42} height={54}/><span>{item.product.name}<small>{item.quantity} × {money.format(item.product.price)}</small></span></div>)}</div>}<dl><div><dt>Subtotal</dt><dd>{money.format(subtotal)}</dd></div><div><dt>{delivery==='pickup'?'Recojo en tienda':'Envío a domicilio'}</dt><dd>{shipping===0?'Gratis':money.format(shipping)}</dd></div><div className="purchase-total"><dt>Total</dt><dd>{money.format(subtotal+shipping)}</dd></div></dl>{step<3?<button className="purchase-primary" type="button" onClick={nextStep}>SIGUIENTE <ArrowRight size={18}/></button>:<button className="purchase-primary" type="submit" form="purchase-form" disabled={placing}>{placing?<LoaderCircle size={17} className="spin"/>:<Check size={17}/>} {placing?'REGISTRANDO…':'CONFIRMAR PEDIDO'}</button>}</aside>
        </div>
      </div>}
    </main>
    <RetailFooter/>
  </div>;
}
