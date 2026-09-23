'use client';

import {createContext, useCallback, useContext, useEffect, useMemo, useRef, useState} from 'react';
import type {Product} from '@/lib/catalog';
import {backendBrowserURL} from '@/lib/backend';

export type CartItem = {product: Product; quantity: number; color: string; size: string};
type AddOptions = {color?: string; size?: string};
type CartContextValue = {items: CartItem[]; count: number; subtotal: number; open: boolean; setOpen:(open:boolean)=>void; add:(product:Product,options?:AddOptions)=>void; remove:(slug:string)=>void; changeQuantity:(slug:string,quantity:number)=>void};

const CartContext = createContext<CartContextValue | null>(null);
const storageKey = 'ascencio-cart-v1';

export function CartProvider({children}:{children:React.ReactNode}) {
  const [items,setItems]=useState<CartItem[]>([]);
  const [open,setOpen]=useState(false);
  const [ready,setReady]=useState(false);
  const [backendReady,setBackendReady]=useState(false);
  const csrfRef=useRef('');

  useEffect(()=>{fetch(backendBrowserURL('/session'),{credentials:'include'}).then(response=>response.json()).then(payload=>{csrfRef.current=payload.csrf??'';setBackendReady(Boolean(payload.csrf));}).catch(()=>{});},[]);
  const syncBackend=useCallback((slug:string,quantity:number,action?:string)=>{if(!csrfRef.current)return;void fetch(backendBrowserURL('/cart'),{method:'POST',credentials:'include',headers:{'Content-Type':'application/json','X-CSRF-Token':csrfRef.current},body:JSON.stringify({slug,quantity,action})}).catch(()=>{});},[]);

  useEffect(()=>{const timer=window.setTimeout(()=>{try{const saved=localStorage.getItem(storageKey);if(saved)setItems(JSON.parse(saved));}catch{}setReady(true);},0);return()=>window.clearTimeout(timer);},[]);
  useEffect(()=>{if(ready)localStorage.setItem(storageKey,JSON.stringify(items));},[items,ready]);
  useEffect(()=>{if(!ready||!backendReady)return;items.forEach(item=>syncBackend(item.product.slug,item.quantity));},[ready,backendReady,items,syncBackend]);

  const add=useCallback((product:Product,options:AddOptions={})=>setItems(current=>{
    const color=options.color??product.colors[0].name;
    const size=options.size??product.sizes[0];
    const found=current.find(item=>item.product.slug===product.slug&&item.color===color&&item.size===size);
    const quantity=found?found.quantity+1:1;
    syncBackend(product.slug,quantity);
    return found?current.map(item=>item===found?{...item,quantity}:item):[...current,{product,quantity,color,size}];
  }),[syncBackend]);
  const remove=useCallback((slug:string)=>{syncBackend(slug,0,'remove');setItems(current=>current.filter(item=>item.product.slug!==slug));},[syncBackend]);
  const changeQuantity=useCallback((slug:string,quantity:number)=>{syncBackend(slug,quantity,quantity<1?'remove':undefined);setItems(current=>quantity<1?current.filter(item=>item.product.slug!==slug):current.map(item=>item.product.slug===slug?{...item,quantity}:item));},[syncBackend]);
  const value=useMemo(()=>({items,count:items.reduce((sum,item)=>sum+item.quantity,0),subtotal:items.reduce((sum,item)=>sum+item.product.price*item.quantity,0),open,setOpen,add,remove,changeQuantity}),[items,open,add,remove,changeQuantity]);
  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
}

export function useCart(){const value=useContext(CartContext);if(!value)throw new Error('useCart must be used inside CartProvider');return value;}
