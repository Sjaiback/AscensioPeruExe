'use client';

import {createContext, useCallback, useContext, useEffect, useMemo, useState} from 'react';
import type {Product} from '@/lib/catalog';

export type CartItem = {product: Product; quantity: number; color: string; size: string};
type AddOptions = {color?: string; size?: string};
type CartContextValue = {items: CartItem[]; count: number; subtotal: number; open: boolean; setOpen:(open:boolean)=>void; add:(product:Product,options?:AddOptions)=>void; remove:(slug:string)=>void; changeQuantity:(slug:string,quantity:number)=>void; clear:()=>void};

const CartContext = createContext<CartContextValue | null>(null);
const storageKey = 'ascencio-cart-v1';
export const cartItemKey = (item:CartItem) => JSON.stringify([item.product.slug,item.color,item.size]);

export function CartProvider({children}:{children:React.ReactNode}) {
  const [items,setItems]=useState<CartItem[]>([]);
  const [open,setOpen]=useState(false);
  const [ready,setReady]=useState(false);

  useEffect(()=>{
    const timer=window.setTimeout(()=>{
      try{
        const saved=JSON.parse(localStorage.getItem(storageKey)??'[]');
        if(Array.isArray(saved))setItems(saved.filter((item:CartItem)=>item?.product?.slug&&Number.isInteger(item.quantity)&&item.quantity>0&&item.quantity<=20&&typeof item.color==='string'&&typeof item.size==='string'));
      }catch{/* Corrupt browser storage must not block shopping. */}
      setReady(true);
    },0);
    return()=>window.clearTimeout(timer);
  },[]);
  useEffect(()=>{if(ready){try{localStorage.setItem(storageKey,JSON.stringify(items));}catch{/* Shopping still works when storage is unavailable. */}}},[items,ready]);

  // The checkout sends one authoritative selection; concurrent cookie writes are avoided.
  const add=useCallback((product:Product,options:AddOptions={})=>setItems(current=>{
    const color=options.color??product.colors[0]?.name??'Natural';
    const size=options.size??product.sizes[0]??'Única';
    const total=current.filter(item=>item.product.slug===product.slug).reduce((sum,item)=>sum+item.quantity,0);
    if(total>=Math.min(20,product.stock??20))return current;
    const found=current.find(item=>item.product.slug===product.slug&&item.color===color&&item.size===size);
    return found?current.map(item=>item===found?{...item,product,quantity:item.quantity+1}:item):[...current,{product,quantity:1,color,size}];
  }),[]);
  const remove=useCallback((key:string)=>setItems(current=>current.filter(item=>cartItemKey(item)!==key&&item.product.slug!==key)),[]);
  const changeQuantity=useCallback((key:string,quantity:number)=>setItems(current=>{
    if(!Number.isFinite(quantity))return current;
    return current.flatMap(item=>{
      if(cartItemKey(item)!==key&&item.product.slug!==key)return [item];
      if(quantity<1)return [];
      const other=current.filter(i=>i!==item&&i.product.slug===item.product.slug).reduce((sum,i)=>sum+i.quantity,0);
      const available=Math.min(20-other,(item.product.stock??20)-other);
      return available<1?[]:[{...item,quantity:Math.min(Math.floor(quantity),available)}];
    });
  }),[]);
  const clear=useCallback(()=>{setItems([]);setOpen(false);try{localStorage.removeItem(storageKey);}catch{}},[]);
  const value=useMemo(()=>({items,count:items.reduce((sum,item)=>sum+item.quantity,0),subtotal:items.reduce((sum,item)=>sum+item.product.price*item.quantity,0),open,setOpen,add,remove,changeQuantity,clear}),[items,open,add,remove,changeQuantity,clear]);
  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
}

export function useCart(){const value=useContext(CartContext);if(!value)throw new Error('useCart must be used inside CartProvider');return value;}
