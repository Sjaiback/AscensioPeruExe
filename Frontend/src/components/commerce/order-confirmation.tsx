'use client';

import {useEffect, useState} from 'react';
import {CheckCircle2, Mail} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {Link} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';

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
      .then(response => response.json())
      .then(data => { if (active) setOrder(data); })
      .catch(() => { if (active) setFailed(true); });
    return () => { active = false; };
  }, []);

  if (failed || !order) {
    return (
      <main className="confirmation-page">
        <div className="confirmation-card">
          <h1>{es ? 'Gracias por tu compra' : 'Thank you for your purchase'}</h1>
          <p className="confirmation-note">{es ? 'Tu pedido fue registrado. Recibirás la confirmación por correo.' : 'Your order was registered. You will receive the confirmation by email.'}</p>
          <Link className="outline-action" href="/catalogo">{t('continue')}</Link>
        </div>
      </main>
    );
  }

  const money = new Intl.NumberFormat(locale, {style: 'currency', currency: 'PEN'});

  return (
    <main className="confirmation-page">
      <div className="confirmation-card">
        <span className="confirmation-icon"><CheckCircle2 size={30}/></span>
        <h1>{es ? '¡Gracias por tu compra!' : 'Thank you for your purchase!'}</h1>
        <p className="confirmation-label">{es ? 'Tu pedido fue registrado' : 'Your order was registered'}</p>
        <p className="confirmation-code">{order.code}</p>
        <dl className="confirmation-details">
          <div><dt>{es ? 'Total' : 'Total'}</dt><dd>{money.format(order.amount ?? 0)}</dd></div>
          <div><dt>{es ? 'Pago' : 'Payment'}</dt><dd>{order.payment}</dd></div>
        </dl>
        <p className="confirmation-note">{order.emailSimulated
          ? `${es ? 'Te enviaremos los datos de cobro y despacho a' : 'We will send you the payment and shipping details to'} ${order.email}.`
          : `${es ? 'Te enviamos la confirmación a' : 'We sent the confirmation to'} ${order.email}.`}</p>
        <div className="confirmation-mail"><Mail size={16}/><span>{order.email}</span></div>
        <Link className="outline-action" href="/catalogo">{t('continue')}</Link>
      </div>
    </main>
  );
}