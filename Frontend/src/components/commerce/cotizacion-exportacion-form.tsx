'use client';

import {FormEvent, useEffect, useState} from 'react';
import {ArrowLeft, LoaderCircle, Send} from 'lucide-react';
import {useLocale} from 'next-intl';
import {useRouter} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';

type Session = {csrf: string};

const incoterms = ['EXW', 'FCA', 'FOB', 'CFR', 'CIF', 'DAP', 'DDP'];

export function CotizacionExportacionForm() {
  const locale = useLocale();
  const router = useRouter();
  const es = locale === 'es';
  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [form, setForm] = useState({
    companyName: '', contactName: '', email: '', phone: '', country: '', city: '',
    quantity: '', preferredIncoterm: '', destinationPlace: '', message: ''
  });

  useEffect(() => {
    fetch(backendBrowserURL('/session'), {credentials: 'include'})
      .then(response => response.json())
      .then(data => setSession(data))
      .catch(() => setSession({csrf: ''}));
  }, []);

  function set<K extends keyof typeof form>(key: K, value: (typeof form)[K]) {
    setForm(current => ({...current, [key]: value}));
    if (error) setError('');
  }

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!session?.csrf) {
      setError('La sesión segura aún está cargando. Inténtalo nuevamente.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/export-quote'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({...form, csrf: session.csrf})
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok || !payload.ok) {
        throw new Error(payload.error ?? 'No se pudo enviar la solicitud. Inténtalo nuevamente.');
      }
      router.push('/cotizacion-confirmacion');
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No se pudo enviar la solicitud.');
    } finally {
      setLoading(false);
    }
  }

  return (
    <main className="interior-page">
      <div className="checkout-shell quote-page">
        <a className="checkout-back" href={`/${locale}/catalogo`}><ArrowLeft size={15}/>{es ? 'Volver a la colección' : 'Back to collection'}</a>
        <header className="checkout-heading">
          <h1>{es ? 'Cotización de exportación' : 'Export quotation'}</h1>
          <p>{es ? 'Cuéntanos tu requerimiento y nuestro equipo de exportación te enviará una cotización con incoterm y moneda.' : 'Tell us your requirement and our export team will send you a quotation with incoterm and currency.'}</p>
        </header>
        <form className="checkout-form" onSubmit={submit} noValidate>
          <section className="checkout-card">
            <div className="checkout-card-title"><div><h2>{es ? 'Datos de tu empresa' : 'Your company details'}</h2></div></div>
            <div className="checkout-fields">
              <label>{es ? 'Empresa' : 'Company'}
                <input value={form.companyName} onChange={event => set('companyName', event.target.value)} required autoComplete="organization"/>
              </label>
              <label>{es ? 'Nombre de contacto' : 'Contact name'}
                <input value={form.contactName} onChange={event => set('contactName', event.target.value)} required autoComplete="name"/>
              </label>
              <label>Email
                <input type="email" value={form.email} onChange={event => set('email', event.target.value)} required autoComplete="email"/>
              </label>
              <label>Teléfono / WhatsApp
                <input value={form.phone} onChange={event => set('phone', event.target.value)} required autoComplete="tel"/>
              </label>
            </div>
          </section>
          <section className="checkout-card">
            <div className="checkout-card-title"><div><h2>{es ? 'Destino y pedido' : 'Destination and order'}</h2></div></div>
            <div className="checkout-fields">
              <label>{es ? 'País de destino (ISO 2)' : 'Destination country (ISO 2)'}
                <input value={form.country} onChange={event => set('country', event.target.value.toUpperCase())} maxLength={2} placeholder="US" required/>
              </label>
              <label>{es ? 'Ciudad' : 'City'}
                <input value={form.city} onChange={event => set('city', event.target.value)} required/>
              </label>
              <label>{es ? 'Cantidad en unidades' : 'Quantity in units'}
                <input type="number" min="1" value={form.quantity} onChange={event => set('quantity', event.target.value)} required/>
              </label>
              <label>Incoterm
                <select value={form.preferredIncoterm} onChange={event => set('preferredIncoterm', event.target.value)}>
                  <option value="">—</option>
                  {incoterms.map(term => <option key={term} value={term}>{term}</option>)}
                </select>
              </label>
              <label className="full-field">{es ? 'Puerto o punto de entrega' : 'Port or delivery point'}
                <input value={form.destinationPlace} onChange={event => set('destinationPlace', event.target.value)} placeholder="Ej. Port of Rotterdam" required/>
              </label>
            </div>
          </section>
          <section className="checkout-card">
            <div className="checkout-card-title"><div><h2>{es ? 'Tu requerimiento' : 'Your requirement'}</h2></div></div>
            <label className="full-field">{es ? 'Describe la pieza y volúmenes que necesitas (mínimo 10 caracteres)' : 'Describe the piece and volumes you need (minimum 10 characters)'}
              <textarea rows={5} value={form.message} onChange={event => set('message', event.target.value)} className="quote-message" required/>
            </label>
          </section>
          {error ? <p className="checkout-error">{error}</p> : null}
          <button className="solid-action checkout-submit" type="submit" disabled={loading}>
            {loading ? <LoaderCircle className="spin" size={17}/> : <Send size={17}/>}
            {es ? 'Solicitar cotización' : 'Request quotation'}
          </button>
        </form>
      </div>
    </main>
  );
}