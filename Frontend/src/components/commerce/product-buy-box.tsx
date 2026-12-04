'use client';

import {Check, Minus, Plus, Truck} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {useState, type CSSProperties} from 'react';
import type {Product} from '@/lib/catalog';
import {Link} from '@/i18n/navigation';
import {useCart} from './cart-provider';

export function ProductBuyBox({product}: {product: Product}) {
  const t = useTranslations('Commerce');
  const locale = useLocale();
  const es = locale === 'es';
  const {add, setOpen, stockFor, remainingFor, items} = useCart();
  const [color, setColor] = useState(product.colors[0]?.name ?? 'Natural');
  const [size, setSize] = useState(product.sizes[0] ?? 'Única');
  const [quantity, setQuantity] = useState(1);
  const [added, setAdded] = useState(false);
  const stock = stockFor(product);
  const remaining = remainingFor(product);
  const inBag = items.some(item => item.product.slug === product.slug);
  const money = new Intl.NumberFormat(es ? 'es-PE' : locale, {style:'currency', currency:'PEN', minimumFractionDigits:2});
  const addSelected = () => {
    if (quantity < 1 || quantity > remaining) return;
    add(product, {color, size, quantity});
    setAdded(true);
    window.setTimeout(() => setAdded(false), 1800);
  };

  return <div className="pd-buy-box">
    <h1>{product.name}</h1>
    <p className="pd-price">{money.format(product.price)}</p>
    {stock > 0 && stock <= 3 && <p className="pd-stock" role="status">{es ? (stock === 1 ? 'Última unidad disponible' : `Últimas ${stock} unidades disponibles`) : `Only ${stock} left`}</p>}

    <fieldset className="pd-choice"><legend>{t('color')}<span>{color}</span></legend><div className="pd-color-options">
      {product.colors.map(option => product.colors.length === 1
        ? <span key={option.name} className="pd-color-swatch is-active" style={{'--swatch':option.hex} as CSSProperties} aria-label={option.name}/>
        : <button key={option.name} type="button" className={color === option.name ? 'pd-color-swatch is-active' : 'pd-color-swatch'} style={{'--swatch':option.hex} as CSSProperties} onClick={() => setColor(option.name)} aria-label={option.name} aria-pressed={color === option.name}/>)}
    </div></fieldset>

    <fieldset className="pd-choice"><legend>{t('size')}</legend><div className="pd-size-options">
      {product.sizes.length <= 1
        ? <span className="pd-size-value">{size}</span>
        : product.sizes.map(option => <button key={option} type="button" className={size === option ? 'is-active' : ''} onClick={() => setSize(option)} aria-pressed={size === option}>{option}</button>)}
    </div></fieldset>

    <div className="pd-purchase">
      <div className="pd-quantity"><span id="pd-quantity-label">{es ? 'Cantidad' : 'Quantity'}</span><div role="group" aria-labelledby="pd-quantity-label">
        <button type="button" disabled={quantity <= 1} aria-label={es ? 'Reducir cantidad' : 'Decrease quantity'} onClick={() => setQuantity(value => Math.max(1, value - 1))}><Minus size={15}/></button>
        <output aria-live="polite">{quantity}</output>
        <button type="button" disabled={quantity >= remaining} aria-label={es ? 'Aumentar cantidad' : 'Increase quantity'} onClick={() => setQuantity(value => Math.min(value + 1, remaining))}><Plus size={15}/></button>
      </div></div>
      <button type="button" className={added ? 'pd-add-button btn is-added' : 'pd-add-button btn'} onClick={addSelected} disabled={remaining === 0 || quantity > remaining}>
        {added ? <><Check size={17}/>{t('added')}</> : stock === 0 ? (es ? 'Agotado' : 'Sold out') : remaining === 0 ? (es ? 'Todas las unidades en tu bolsa' : 'All units in your bag') : t('add')}
      </button>
      <p className="pd-purchase-feedback" role="status">{quantity > remaining && stock > 0 ? (es ? `Puedes añadir ${remaining} unidades más. Ajusta la cantidad.` : `You can add ${remaining} more units. Adjust the quantity.`) : added ? (es ? 'Prenda añadida a tu bolsa.' : 'Added to your bag.') : ''}</p>
      {inBag && <button type="button" className="pd-bag-link" onClick={() => setOpen(true)}>{t('viewBag')}</button>}
    </div>

    <section className="pd-details" aria-labelledby="pd-details-title"><h2 id="pd-details-title">{es ? 'Detalles de la prenda' : 'Product details'}</h2><p>{product.description}</p>{product.fiber && <p>{product.fiber}</p>}</section>
    <div className="pd-service-links"><Link href="/terminos"><Truck size={17} strokeWidth={1.4}/>{es ? 'Envíos y devoluciones' : 'Delivery and returns'}</Link><Link href="/contacto">{es ? 'Ayuda con esta prenda' : 'Help with this piece'}</Link></div>
  </div>;
}
