'use client';

import {useCallback,useEffect,useRef,useState} from 'react';
import {MapPin,Plus} from 'lucide-react';
import {backendBrowserURL} from '@/lib/backend';

export type DeliveryAddress={id:number;label:string;street:string;number:string;apartment:string;district:string;city:string;region:string;reference:string;isDefault:boolean};
export const emptyAddress:DeliveryAddress={id:0,label:'',street:'',number:'',apartment:'',district:'',city:'',region:'',reference:'',isDefault:false};
type AddressResult={properties?:{name?:string;street?:string;housenumber?:string;district?:string;city?:string;county?:string;state?:string;postcode?:string}};

async function readResponse(response:Response){
 const text=await response.text();
 try{return text?JSON.parse(text):{};}catch{return {error:response.ok?'Respuesta inválida del servidor.':'No pudimos conectar con el servicio de direcciones.'};}
}

export function DeliveryAddresses({authenticated,csrf,onChange,disabled=false}:{authenticated:boolean;csrf:string;onChange:(address:DeliveryAddress|null)=>void;disabled?:boolean}){
 const [addresses,setAddresses]=useState<DeliveryAddress[]>([]),[selected,setSelected]=useState(0);
 const [draft,setDraft]=useState<DeliveryAddress>({...emptyAddress}),[editing,setEditing]=useState<number|null>(0);
 const [loading,setLoading]=useState(authenticated),[busy,setBusy]=useState(false),[error,setError]=useState('');
 const [addressQuery,setAddressQuery]=useState(''),[addressResults,setAddressResults]=useState<AddressResult[]>([]),[searching,setSearching]=useState(false);
 const editorRef=useRef<HTMLDivElement>(null);
 const load=useCallback(async(signal?:AbortSignal)=>{
  setLoading(true);setError('');
  try{const response=await fetch(backendBrowserURL('/addresses'),{credentials:'include',signal});const data=await readResponse(response);if(!response.ok)throw Error(data.error||'No pudimos cargar tus direcciones.');
   const rows:DeliveryAddress[]=data.addresses;setAddresses(rows);const initial=rows.find(a=>a.isDefault)||rows[0];setSelected(initial?.id||0);setEditing(initial?null:0);onChange(initial||{...emptyAddress});
  }catch(cause){if(signal?.aborted)return;setError(cause instanceof Error?cause.message:'No pudimos cargar tus direcciones.');onChange(null);}finally{if(!signal?.aborted)setLoading(false);}
 },[onChange]);
 useEffect(()=>{if(!authenticated)return;const controller=new AbortController();const timer=window.setTimeout(()=>void load(controller.signal),0);return()=>{window.clearTimeout(timer);controller.abort();};},[authenticated,load]);

 function choose(address:DeliveryAddress){setSelected(address.id);setEditing(null);setError('');onChange(address);}
 function edit(address?:DeliveryAddress){const value=address?{...address,id:0}:{...emptyAddress};setDraft(value);setEditing(address?.id||0);onChange(value);setError('');}
 function update(key:keyof DeliveryAddress,value:string|boolean){const next={...draft,[key]:value};setDraft(next);onChange(next);}
 async function searchAddress(){
  const query=addressQuery.trim();if(query.length<4){setError('Escribe una dirección más completa para buscarla.');return;}
  setSearching(true);setError('');setAddressResults([]);
  try{const url='https://photon.komoot.io/api/?q='+encodeURIComponent(`${query}, Perú`)+'&limit=5';const response=await fetch(url);if(!response.ok)throw Error('No se pudo consultar el buscador de direcciones.');const data=await response.json() as {features?:AddressResult[]};setAddressResults(Array.isArray(data.features)?data.features:[]);if(!data.features?.length)setError('No encontramos esa dirección. Puedes completarla manualmente.');}
  catch(cause){setError(cause instanceof Error?cause.message:'No se pudo buscar la dirección.');}
  finally{setSearching(false);}
 }
 function chooseAddress(result:AddressResult){
  const p=result.properties??{};const next={...draft,street:p.street||p.name||draft.street,number:p.housenumber||draft.number,district:p.district||p.city||draft.district,city:p.county||p.city||draft.city,region:p.state||draft.region};
  setDraft(next);onChange(next);setAddressQuery('');setAddressResults([]);setError('');
 }
 async function mutate(method:string,address:DeliveryAddress){
  const response=await fetch(backendBrowserURL('/addresses'),{method,credentials:'include',headers:{'Content-Type':'application/json'},body:JSON.stringify({...address,csrf})});
  const data=await readResponse(response);if(!response.ok)throw Error(data.error||'No pudimos actualizar tus direcciones.');return data.address as DeliveryAddress;
 }
 async function save(){
  const controls=editorRef.current?.querySelectorAll<HTMLInputElement|HTMLTextAreaElement>('input,textarea');
  for(const control of controls??[])if(!control.reportValidity())return;
  setBusy(true);setError('');onChange(null);
  try{const saved=await mutate(editing?'PUT':'POST',{...draft,id:editing||0});setAddresses(current=>[...current.filter(a=>a.id!==saved.id).map(a=>saved.isDefault?{...a,isDefault:false}:a),saved]);choose(saved);}catch(cause){onChange(draft);setError(cause instanceof Error?cause.message:'No pudimos guardar la dirección.');}finally{setBusy(false);}
 }
 async function makeDefault(address:DeliveryAddress){setBusy(true);setError('');try{const saved=await mutate('PUT',{...address,isDefault:true});setAddresses(current=>current.map(a=>a.id===saved.id?saved:{...a,isDefault:false}));choose(saved);}catch(cause){setError(cause instanceof Error?cause.message:'No pudimos actualizar la dirección.');}finally{setBusy(false);}}
 async function remove(address:DeliveryAddress){setBusy(true);setError('');onChange(null);try{await mutate('DELETE',address);await load();}catch(cause){onChange(addresses.find(a=>a.id===selected)||null);setError(cause instanceof Error?cause.message:'No pudimos eliminar la dirección.');}finally{setBusy(false);}}

 return <div className="purchase-addresses" aria-busy={loading||busy}>
  {loading?<p role="status">Cargando tus direcciones…</p>:<>
   {addresses.length>0&&<div className="purchase-address-list" role="radiogroup" aria-label="Direcciones guardadas">{addresses.map(a=><div className={`purchase-address-card ${selected===a.id&&editing===null?'is-selected':''}`} key={a.id}>
    <label><input type="radio" name="saved_address" checked={selected===a.id&&editing===null} onChange={()=>choose(a)} disabled={busy||disabled}/><MapPin size={20}/><span><strong>{a.label}</strong>{a.isDefault&&<small className="purchase-address-default">Predeterminada</small>}<span>{a.street} {a.number}{a.apartment?`, ${a.apartment}`:''}</span><span>{a.district}, {a.city}, {a.region}</span>{a.reference&&<small>Referencia: {a.reference}</small>}</span></label>
    <div className="purchase-address-actions"><button type="button" onClick={()=>edit(a)} disabled={busy||disabled}>Editar</button>{!a.isDefault&&<button type="button" onClick={()=>makeDefault(a)} disabled={busy||disabled}>Hacer predeterminada</button>}<button type="button" onClick={()=>remove(a)} disabled={busy||disabled}>Eliminar</button></div>
   </div>)}</div>}
   {editing===null?<button type="button" className="purchase-address-add" disabled={busy||disabled} onClick={()=>edit()}><Plus size={16}/>Añadir otra dirección</button>:<div className="purchase-address-editor" ref={editorRef}>
    <h3>{editing?'Editar dirección':addresses.length?'Nueva dirección':'Dirección de entrega'}</h3>
    <div className="purchase-address-search">
     <label>Dirección<input value={addressQuery} onChange={e=>setAddressQuery(e.target.value)} placeholder="Ej. Av. Arequipa 123, Lima" maxLength={180} disabled={busy||disabled} onKeyDown={e=>{if(e.key==='Enter'){e.preventDefault();void searchAddress();}}}/></label>
     <button type="button" onClick={()=>void searchAddress()} disabled={busy||disabled||searching}>{searching?'Buscando…':'Buscar'}</button>
     {addressResults.length>0&&<div className="purchase-address-results" role="listbox" aria-label="Resultados de dirección">{addressResults.map((result,index)=>{const p=result.properties??{};return <button type="button" key={`${p.street}-${p.housenumber}-${index}`} onClick={()=>chooseAddress(result)}><strong>{[p.street,p.housenumber].filter(Boolean).join(' ')||p.name}</strong><span>{[p.district,p.county,p.state].filter(Boolean).join(', ')}</span></button>})}</div>}
    </div>
    <div className="purchase-fields">
     {authenticated&&<label className="purchase-full">Tipo de recojo<select value={draft.label} onChange={e=>update('label',e.target.value)} disabled={busy||disabled}><option value="">Selecciona una opción</option><option value="Casa">Casa</option><option value="Oficina">Oficina</option><option value="Tienda">Tienda</option><option value="Hotel">Hotel</option><option value="Otro">Otro</option>{draft.label&&!['Casa','Oficina','Tienda','Hotel','Otro'].includes(draft.label)&&<option value={draft.label}>{draft.label}</option>}</select></label>}
     <label className="purchase-full">Calle o avenida<input autoComplete="address-line1" value={draft.street} onChange={e=>update('street',e.target.value)} required maxLength={180} disabled={busy||disabled}/></label>
     <label>Número<input value={draft.number} onChange={e=>update('number',e.target.value)} placeholder="Ej. 123 o S/N" required maxLength={30} disabled={busy||disabled}/></label>
     <label>Departamento / interior<input autoComplete="address-line2" value={draft.apartment} onChange={e=>update('apartment',e.target.value)} maxLength={60} disabled={busy||disabled}/></label>
     <label>Región<input autoComplete="address-level1" value={draft.region} onChange={e=>update('region',e.target.value)} required maxLength={120} disabled={busy||disabled}/></label>
     <label>Ciudad / provincia<input autoComplete="address-level2" value={draft.city} onChange={e=>update('city',e.target.value)} required maxLength={120} disabled={busy||disabled}/></label>
     <label className="purchase-full">Distrito<input autoComplete="address-level3" value={draft.district} onChange={e=>update('district',e.target.value)} required maxLength={120} disabled={busy||disabled}/></label>
     <label className="purchase-full">Referencia<textarea value={draft.reference} onChange={e=>update('reference',e.target.value)} placeholder="Ej. Frente al parque, puerta marrón" rows={2} maxLength={500} disabled={busy||disabled}/></label>
    </div>
    {authenticated&&<><label className="purchase-terms"><input type="checkbox" checked={draft.isDefault} onChange={e=>update('isDefault',e.target.checked)} disabled={busy||disabled}/>Usar como predeterminada</label><div className="purchase-address-actions"><button type="button" className="purchase-primary" disabled={busy||disabled} onClick={save}>{busy?'Guardando…':'Guardar dirección'}</button>{addresses.length>0&&<button type="button" disabled={busy||disabled} onClick={()=>choose(addresses.find(a=>a.id===selected)||addresses[0])}>Cancelar</button>}</div></>}
   </div>}
  </>}
  {error&&<div className="purchase-error" role="alert">{error}{authenticated&&<button type="button" className="purchase-address-add" onClick={()=>void load()} disabled={busy||disabled}>Volver a cargar direcciones</button>}</div>}
 </div>;
}
