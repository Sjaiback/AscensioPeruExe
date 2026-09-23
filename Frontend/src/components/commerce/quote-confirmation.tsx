'use client';

import {CheckCircle2} from 'lucide-react';
import {useLocale} from 'next-intl';
import {Link} from '@/i18n/navigation';

export function QuoteConfirmation() {
  const locale = useLocale();
  const es = locale === 'es';
  return (
    <main className="confirmation-page">
      <div className="confirmation-card">
        <span className="confirmation-icon"><CheckCircle2 size={30}/></span>
        <h1>{es ? 'Cotización solicitada' : 'Quotation requested'}</h1>
        <p className="confirmation-label">{es ? 'Solicitud recibida' : 'Request received'}</p>
        <p className="confirmation-note">
          {es
            ? 'Recibimos tu solicitud. Nuestro equipo de exportación te enviará la cotización con incoterm y moneda a la brevedad.'
            : 'We received your request. Our export team will send you the quotation with incoterm and currency shortly.'}
        </p>
        <Link className="outline-action" href="/catalogo">{es ? 'Volver al catálogo' : 'Back to catalog'}</Link>
      </div>
    </main>
  );
}