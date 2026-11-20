'use client';

import {Check, Minus, Plus} from 'lucide-react';
import {useLocale,useTranslations} from 'next-intl';
import {useState} from 'react';
import type {Product} from '@/lib/catalog';
import {useCart} from './cart-provider';

export function ProductBuyBox({product}:{product:Product}){
  const t=useTranslations('Commerce');const locale=useLocale();const {add,setOpen,stockFor,remainingFor}=useCart();
  const [color,setColor]=useState(product.colors[0].name);const [size,setSize]=useState(product.sizes[0]);const [quantity,setQuantity]=useState(1);const [added,setAdded]=useState(false);
  const stock=stockFor(product);const remaining=remainingFor(product);
  const money=new Intl.NumberFormat(locale,{style:'currency',currency:'PEN',maximumFractionDigits:0});
  const addSelected=()=>{if(quantity>remaining)return;add(product,{color,size,quantity});setAdded(true);window.setTimeout(()=>setAdded(false),1800);};
  return <div className="product-buy-box"><p className="eyebrow">{product.category} · {product.fiber}</p><h1>{product.name}</h1><div className="product-price"><strong>{money.format(product.price)}</strong><span>{locale==='es'?t('taxIncluded'):t('referencePrice')}</span></div>{stock>0 && stock<=3 && <p className="product-stock-alert-inline">{locale==='es'?`Últimas ${stock} unidades disponibles`:`Only ${stock} units available`}</p>}<p className="product-lead">{product.description}</p>
    <fieldset><legend>{t('color')} <span>{color}</span></legend><div className="color-options">{product.colors.map(option=><button className={color===option.name?'is-active':''} style={{'--swatch':option.hex} as React.CSSProperties} onClick={()=>setColor(option.name)} aria-label={option.name} type="button" key={option.name}/>)}</div></fieldset>
    <fieldset><legend>{t('size')} <span>{size}</span></legend><div className="size-options">{product.sizes.map(option=><button className={size===option?'is-active':''} onClick={()=>setSize(option)} type="button" key={option}>{option}</button>)}</div></fieldset>
    <div className="product-purchase"><div className="quantity-stepper large"><button disabled={quantity<=1} aria-label="Reducir cantidad" onClick={()=>setQuantity(Math.max(1,quantity-1))}><Minus size={14}/></button><span>{quantity}</span><button disabled={quantity>=remaining} aria-label="Aumentar cantidad" onClick={()=>setQuantity(Math.min(quantity+1,remaining))}><Plus size={14}/></button></div><button className={`solid-action ${added?'is-added':''}`} onClick={addSelected} disabled={remaining===0||quantity>remaining}>{added?<><Check size={17}/>{t('added')}</>:stock===0?(locale==='es'?'Agotado':'Sold out'):remaining===0?(locale==='es'?'Todo el stock en tu bolsa':'All stock in your bag'):t('add')}</button></div>{quantity>remaining&&stock>0&&<p className="product-stock-notice" role="status">{locale==='es'?`Puedes añadir ${remaining} unidades más. Ajusta la cantidad.`:`You can add ${remaining} more units. Adjust the quantity.`}</p>}
    <button className="text-action" onClick={()=>setOpen(true)}>{t('viewBag')}</button><div className="purchase-assurances"><p><strong>{t('shippingTitle')}</strong>{locale==='es'?t('shippingPeru'):t('exportNotice')}</p><p><strong>{t('traceabilityTitle')}</strong>{t('traceabilityBody')}</p></div>
  </div>;
}
