'use client';

import {FormEvent, useEffect, useState} from 'react';
import {LoaderCircle, ShieldCheck} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {useRouter} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';

type Session = {csrf: string};

const copy: Record<string, {eyebrow: string; title: string; intro: string; submit: string}> = {
  es: {eyebrow: 'Libro de reclamaciones', title: 'Libro de Reclamaciones', intro: 'Registra tu queja o reclamo sobre un producto o servicio. Te responderemos en los plazos de ley.', submit: 'Registrar reclamación'},
  en: {eyebrow: 'Complaints book', title: 'Complaints Book', intro: 'File a complaint about a product or service. We will reply within the legal deadlines.', submit: 'File complaint'},
  it: {eyebrow: 'Registro reclami', title: 'Registro Reclami', intro: 'Registra un reclamo su un prodotto o servizio. Risponderemo nei termini di legge.', submit: 'Registra reclamo'},
  fr: {eyebrow: 'Registre des réclamations', title: 'Registre des Réclamations', intro: 'Déposez une réclamation concernant un produit ou un service. Nous répondrons dans les délais légaux.', submit: 'Déposer la réclamation'},
  pl: {eyebrow: 'Księga reklamacji', title: 'Księga Reklamacji', intro: 'Złóż skargę lub reklamację dotyczącą produktu lub usługi. Odpowiemy w terminach przewidzianych prawem.', submit: 'Złóż reklamację'}
};

export function LibroReclamacionesForm() {
  const locale = useLocale();
  const router = useRouter();
  const t = copy[locale] ?? copy.es;
  const c = useTranslations('Pages');

  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const [form, setForm] = useState({
    consumerName: '', documentType: 'DNI', documentNumber: '', email: '', phone: '',
    address: '', orderCode: '', amount: '', itemType: 'producto', itemDescription: '',
    minorGuardian: '', preferredResponse: '', description: '', request: '', acceptTerms: false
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
      const response = await fetch(backendBrowserURL('/claims'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({...form, csrf: session.csrf})
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok || !payload.ok) {
        throw new Error(payload.error ?? 'No se pudo registrar la reclamación. Inténtalo nuevamente.');
      }
      router.push('/reclamo-confirmacion');
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No se pudo registrar la reclamación.');
    } finally {
      setLoading(false);
    }
  }

  return (
    <main className="interior-page">
      <div className="local-page-hero">
        <p className="eyebrow">{t.eyebrow}</p>
        <h1>{t.title}</h1>
        <p>{t.intro}</p>
      </div>
      <div className="claims-shell">
        <form className="checkout-form claims-form" onSubmit={submit} noValidate>
          <section className="checkout-card">
            <div className="checkout-card-title"><div><h2>Datos del consumidor</h2></div></div>
            <div className="checkout-fields">
              <label className="full-field">Nombre completo
                <input value={form.consumerName} onChange={event => set('consumerName', event.target.value)} required autoComplete="name"/>
              </label>
              <label>Tipo de documento
                <select value={form.documentType} onChange={event => set('documentType', event.target.value)}>
                  <option value="DNI">DNI</option>
                  <option value="CE">Carné de extranjería</option>
                  <option value="RUC">RUC</option>
                  <option value="PASSPORT">Pasaporte</option>
                </select>
              </label>
              <label>Número de documento
                <input value={form.documentNumber} onChange={event => set('documentNumber', event.target.value)} placeholder="Ej. 20123456" inputMode="numeric" required/>
              </label>
              <label>Correo electrónico
                <input type="email" value={form.email} onChange={event => set('email', event.target.value)} autoComplete="email" required/>
              </label>
              <label>Teléfono
                <input value={form.phone} onChange={event => set('phone', event.target.value)} autoComplete="tel" required/>
              </label>
              <label className="full-field">Dirección
                <input value={form.address} onChange={event => set('address', event.target.value)} autoComplete="street-address"/>
              </label>
            </div>
          </section>

          <section className="checkout-card">
            <div className="checkout-card-title"><div><h2>Datos de la compra</h2></div></div>
            <div className="checkout-fields">
              <label>Código de pedido (opcional)
                <input value={form.orderCode} onChange={event => set('orderCode', event.target.value)} placeholder="Ej. ASC-260918-XXXXXX"/>
              </label>
              <label>Monto reclamado (opcional)
                <input value={form.amount} onChange={event => set('amount', event.target.value)} placeholder="Ej. 289.00" inputMode="decimal"/>
              </label>
              <label>Tipo
                <select value={form.itemType} onChange={event => set('itemType', event.target.value)}>
                  <option value="producto">Producto</option>
                  <option value="servicio">Servicio</option>
                </select>
              </label>
              <label>Detalle del producto o servicio
                <input value={form.itemDescription} onChange={event => set('itemDescription', event.target.value)} required/>
              </label>
              <label className="full-field">Representante si eres menor de edad
                <input value={form.minorGuardian} onChange={event => set('minorGuardian', event.target.value)}/>
              </label>
            </div>
          </section>

          <section className="checkout-card">
            <div className="checkout-card-title"><div><h2>Tu reclamación</h2></div></div>
            <div className="checkout-fields">
              <label className="full-field">Respuesta que esperas
                <select value={form.preferredResponse} onChange={event => set('preferredResponse', event.target.value)}>
                  <option value="">Selecciona una opción</option>
                  <option value="devolucion">Devolución del importe</option>
                  <option value="reposicion">Reemplazo del producto</option>
                  <option value="reparacion">Reparación / atención del servicio</option>
                  <option value="otra">Otra</option>
                </select>
              </label>
              <label className="full-field">Describe el problema
                <textarea rows={3} value={form.description} onChange={event => set('description', event.target.value)} placeholder="Cuéntanos qué pasó (mínimo 10 caracteres)" required/>
              </label>
              <label className="full-field">Qué pides (pedido concreto)
                <textarea rows={3} value={form.request} onChange={event => set('request', event.target.value)} placeholder="Ej. Solicitamos la reposición del producto en talla M" required/>
              </label>
            </div>
          </section>

          <label className="claims-terms">
            <input type="checkbox" checked={form.acceptTerms} onChange={event => set('acceptTerms', event.target.checked)}/>
            <span>Acepto los términos del libro de reclamaciones y la política de privacidad.</span>
          </label>

          {error ? <p className="checkout-error">{error}</p> : null}

          <button className="solid-action checkout-submit" type="submit" disabled={loading}>
            {loading ? <LoaderCircle className="spin" size={17}/> : <ShieldCheck size={17}/>}
            {t.submit}
          </button>
          <p className="checkout-privacy"><ShieldCheck size={15}/>{c('contactAction')}</p>
        </form>
      </div>
    </main>
  );
}