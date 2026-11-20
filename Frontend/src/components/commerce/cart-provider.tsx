'use client';

import {createContext, useCallback, useContext, useEffect, useMemo, useState} from 'react';
import type {Product} from '@/lib/catalog';

export type CartItem = {product: Product; quantity: number; color: string; size: string};
type AddOptions = {color?: string; size?: string; quantity?: number};
type CartContextValue = {items: CartItem[]; count: number; subtotal: number; open: boolean; setOpen:(open:boolean)=>void; add:(product:Product,options?:AddOptions)=>void; remove:(slug:string)=>void; changeQuantity:(slug:string,quantity:number)=>void; clear:()=>void; stockFor:(product:Product)=>number; remainingFor:(product:Product)=>number};

const CartContext = createContext<CartContextValue | null>(null);
const storageKey = 'ascencio-cart-v1';
export const cartItemKey = (item:CartItem) => JSON.stringify([item.product.slug,item.color,item.size]);

export function CartProvider({children}:{children:React.ReactNode}) {
  const [items,setItems]=useState<CartItem[]>([]);
  const [open,setOpen]=useState(false);
  const [ready,setReady]=useState(false);
  const [stocks,setStocks]=useState<Record<string,number>>({});
  // Refresh saved carts and open catalogues against the current server stock.
  useEffect(()=>{
    let stopped=false;
    const refresh=async()=>{
      try {
        const response=await fetch('/backend-api/products',{cache:'no-store',credentials:'include'});
        if(!response.ok)return;
        const payload=await response.json();
        if(!Array.isArray(payload.products))return;
        const latest:Record<string,number>={};
        for(const product of payload.products){
          if(typeof product.slug==='string'&&Number.isInteger(product.stock)&&product.stock>=0)latest[product.slug]=product.stock;
        }
        if(stopped)return;
        setStocks(latest);
        setItems(current=>current.map(item=>latest[item.product.slug]===undefined?item:{...item,product:{...item.product,stock:latest[item.product.slug]}}));
      }catch{/* The server validates stock again when confirming the order. */}
    };
    void refresh();
    const timer=window.setInterval(()=>void refresh(),30000);
    window.addEventListener('focus',refresh);
    return()=>{stopped=true;window.clearInterval(timer);window.removeEventListener('focus',refresh);};
  },[]);
  const stockFor=useCallback((product:Product)=>stocks[product.slug]??Math.max(0,Math.floor(product.stock??0)),[stocks]);
  const remainingFor=useCallback((product:Product)=>Math.max(0,Math.min(20,stockFor(product))-items.filter(item=>item.product.slug===product.slug).reduce((sum,item)=>sum+item.quantity,0)),[items,stockFor]);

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
    const quantity=options.quantity??1;
    if(!Number.isInteger(quantity)||quantity<1||total+quantity>Math.min(20,stockFor(product)))return current;
    const found=current.find(item=>item.product.slug===product.slug&&item.color===color&&item.size===size);
    return found?current.map(item=>item===found?{...item,product,quantity:item.quantity+quantity}:item):[...current,{product:{...product,stock:stockFor(product)},quantity,color,size}];
  }),[stockFor]);
  const remove=useCallback((key:string)=>setItems(current=>current.filter(item=>cartItemKey(item)!==key&&item.product.slug!==key)),[]);
  const changeQuantity=useCallback((key:string,quantity:number)=>setItems(current=>{
    if(!Number.isFinite(quantity))return current;
    return current.flatMap(item=>{
      if(cartItemKey(item)!==key&&item.product.slug!==key)return [item];
      if(quantity<1)return [];
      const other=current.filter(i=>i!==item&&i.product.slug===item.product.slug).reduce((sum,i)=>sum+i.quantity,0);
      const available=Math.min(20-other,stockFor(item.product)-other);
      return available<1?[]:[{...item,quantity:Math.min(Math.floor(quantity),available)}];
    });
  }),[stockFor]);
  const clear=useCallback(()=>{setItems([]);setOpen(false);try{localStorage.removeItem(storageKey);}catch{}},[]);
  const value=useMemo(()=>({items,count:items.reduce((sum,item)=>sum+item.quantity,0),subtotal:items.reduce((sum,item)=>sum+item.product.price*item.quantity,0),open,setOpen,add,remove,changeQuantity,clear,stockFor,remainingFor}),[items,open,add,remove,changeQuantity,clear,stockFor,remainingFor]);
  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
}

export function useCart(){const value=useContext(CartContext);if(!value)throw new Error('useCart must be used inside CartProvider');return value;}
