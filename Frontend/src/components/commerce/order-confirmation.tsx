'use client';

import {useEffect, useState} from 'react';
import {CheckCircle2, Info, LoaderCircle, Mail} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {Link} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';
import './checkout.css';

type Order = {code?: string; email?: string; amount?: number; payment?: string; emailSimulated?: boolean};

export function OrderConfirmation() {
  const locale = useLocale();
  const t = useTranslations('Commerce');
  const es = locale === 'es';
  const [order, setOrder] = useState<Order | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    let active = true;
    fetch(backendBrowserURL('/order-confirmation'), {credentials: 'include'})
      .then(async response => {if(!response.ok)throw Error('confirmation');return response.json();})
      .then(data => {if(!data.code)throw Error('confirmation');if(active)setOrder(data);})
      .catch(() => { if (active) setFailed(true); });
    return () => { active = false; };
  }, []);

  if (!failed && !order) return <main className="payment-checkout"><div className="payment-state" role="status"><LoaderCircle className="spin" size={25}/><h1>{es?'Consultando tu pedido…':'Loading your order…'}</h1></div></main>;

  if (failed || !order) {
    return (
      <main className="payment-checkout">
        <div className="payment-state">
          <Info size={28}/><h1>{es ? 'No encontramos un pedido reciente' : 'No recent order found'}</h1>
          <p>{es ? 'No podemos confirmar un pedido desde esta sesión. Si acabas de enviarlo y hubo un error de conexión, comprueba su registro con el taller antes de repetirlo.' : 'We cannot confirm an order from this session. If you just submitted one and the connection failed, check with the workshop before repeating it.'}</p>
          <Link className="payment-primary" href="/catalogo">{t('continue')}</Link>
        </div>
      </main>
    );
  }

  const money = new Intl.NumberFormat(locale, {style: 'currency', currency: 'PEN'});

  return (
    <main className="payment-checkout">
      <div className="payment-confirmation">
        <span className="confirmation-icon"><CheckCircle2 size={30}/></span>
        <h1>{es ? 'Tu pedido ya está en el taller.' : 'Your order is with the workshop.'}</h1>
        <p className="confirmation-label">{es ? 'Tu pedido fue registrado' : 'Your order was registered'}</p>
        <p className="confirmation-code">{order.code}</p>
        <dl className="confirmation-details">
          <div><dt>{es ? 'Importe registrado' : 'Recorded amount'}</dt><dd>{money.format(order.amount ?? 0)}</dd></div>
          <div><dt>{es ? 'Pago' : 'Payment'}</dt><dd>{order.payment}</dd></div>
        </dl>
        <div className="payment-method-detail"><Info size={17}/><p>{es?'Registrar el pedido no confirma un pago. El taller coordinará contigo el envío y los datos de cobro.':'Registering an order does not confirm payment. The workshop will coordinate shipping and payment details with you.'}</p></div>
        <p className="confirmation-note">{order.emailSimulated
          ? (es?'El correo está en modo de prueba: no se ha enviado ningún mensaje.':'Email is in test mode: no message has been sent.')
          : (es?'Correo de contacto para coordinar el pedido:':'Contact email for your order:')}</p>
        <div className="confirmation-mail"><Mail size={16}/><span>{order.email}</span></div>
        <Link className="payment-primary" href="/catalogo">{t('continue')}</Link>
      </div>
    </main>
  );
}
