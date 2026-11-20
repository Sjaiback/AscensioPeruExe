'use client';

import * as Dialog from '@radix-ui/react-dialog';
import Image from 'next/image';
import {Minus, Plus, ShoppingBag, Trash2, X} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {cartItemKey, useCart} from './cart-provider';

export function CartDrawer(){
  const t=useTranslations('Commerce');
  const locale=useLocale();
  const {items,count,subtotal,open,setOpen,remove,changeQuantity,remainingFor,stockFor}=useCart();
  const national=locale==='es';
  const singular:Record<string,string>={es:'pieza',en:'piece',it:'pezzo',fr:'pièce',pl:'sztuka'};
  const money=new Intl.NumberFormat(locale,{style:'currency',currency:national?'PEN':'USD',maximumFractionDigits:0});
  return <Dialog.Root open={open} onOpenChange={setOpen}>
    <Dialog.Trigger className="cart-trigger" aria-label={t('bag')}><ShoppingBag size={23} strokeWidth={1.4}/><span>{count}</span></Dialog.Trigger>
    <Dialog.Portal><Dialog.Overlay className="cart-overlay"/><Dialog.Content className="cart-drawer">
      <header><div><p>{t('bag')}</p><Dialog.Title>{count?`${count} ${count===1?(singular[locale]??'piece'):t('pieces')}`:t('emptyTitle')}</Dialog.Title></div><Dialog.Close aria-label={t('close')}><X size={24} strokeWidth={1.2}/></Dialog.Close></header>
      {items.length===0?<div className="cart-empty"><ShoppingBag size={34} strokeWidth={1}/><h3>{t('emptyTitle')}</h3><p>{t('emptyBody')}</p><Dialog.Close className="solid-action">{t('continue')}</Dialog.Close></div>:<>
        <div className="cart-lines">{items.map(item=><article key={`${item.product.slug}-${item.color}-${item.size}`}><figure><Image src={item.product.image} fill sizes="96px" alt=""/></figure><div className="cart-line-copy"><div><p>{item.product.name}</p><span>{item.color} · {item.size}</span></div><strong>{money.format(item.product.price)}</strong><div className="quantity-stepper"><button onClick={()=>changeQuantity(cartItemKey(item),item.quantity-1)} aria-label={t('decrease')}><Minus size={13}/></button><span>{item.quantity}</span><button disabled={remainingFor(item.product)===0} onClick={()=>changeQuantity(cartItemKey(item),item.quantity+1)} aria-label={t('increase')}><Plus size={13}/></button></div>{remainingFor(item.product)===0&&<span className="product-stock-notice">{national?`Disponibles: ${stockFor(item.product)}`:`Available: ${stockFor(item.product)}`}</span>}<button className="remove-line" onClick={()=>remove(cartItemKey(item))} aria-label={t('remove')}><Trash2 size={14}/></button></div></article>)}</div>
        <div className="cart-summary"><div><span>{t('subtotal')}</span><strong>{money.format(subtotal)}</strong></div><p>{national?t('shippingPeru'):t('exportNotice')}</p><a className="solid-action" href={national?`/${locale}/checkout`:`/${locale}/cotizacion-exportacion`}>{national?t('checkout'):t('quote')}</a></div>
      </>}
    </Dialog.Content></Dialog.Portal>
  </Dialog.Root>;
}
