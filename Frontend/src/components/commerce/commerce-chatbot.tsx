'use client';

import {FormEvent, useState} from 'react';

const quick = ['¿Cómo comprar?', '¿Cuánto demora el envío?', '¿Cómo cuidar la alpaca?'];

function reply(question: string) {
  const text = question.toLowerCase();
  if (text.includes('envío') || text.includes('envio') || text.includes('demora')) return 'Realizamos envíos en Perú. El plazo y costo se confirman según tu dirección antes de pagar.';
  if (text.includes('cuid') || text.includes('lavar')) return 'Recomendamos lavar a mano con agua fría, usar jabón suave y secar la pieza extendida, lejos del sol directo.';
  if (text.includes('compr') || text.includes('pagar') || text.includes('pedido')) return 'Elige una pieza, agrégala a tu bolsa y continúa al checkout. Allí podrás indicar entrega y método de pago.';
  if (text.includes('alpaca') || text.includes('fibra') || text.includes('material')) return 'Trabajamos principalmente con fibras de alpaca seleccionadas y composiciones detalladas en cada ficha.';
  return 'Puedo ayudarte con compras, envíos, pagos, materiales y cuidado de las prendas. ¿Qué deseas saber?';
}

export function CommerceChatbot() {
  const [open, setOpen] = useState(false);
  const [input, setInput] = useState('');
  const [messages, setMessages] = useState([{text: 'Hola. ¿En qué puedo ayudarte?', bot: true}]);
  const send = (value: string) => {
    const text = value.trim();
    if (!text) return;
    setInput('');
    setMessages(current => [...current, {text, bot: false}, {text: reply(text), bot: true}]);
  };
  const submit = (event: FormEvent) => { event.preventDefault(); send(input); };
  return <div className="commerce-chatbot">
    {open ? <section className="commerce-chatbot-panel" aria-label="Asistente de compras">
      <header><div><strong>Asistente Ascencio</strong><small>Estamos para ayudarte</small></div><button type="button" onClick={() => setOpen(false)} aria-label="Cerrar">×</button></header>
      <div className="commerce-chatbot-messages">{messages.map((message, index) => <div key={`${index}-${message.text}`} className={message.bot ? 'bot' : 'user'}>{message.text}</div>)}</div>
      <div className="commerce-chatbot-quick">{quick.map(item => <button type="button" key={item} onClick={() => send(item)}>{item}</button>)}</div>
      <form onSubmit={submit}><input value={input} onChange={event => setInput(event.target.value)} placeholder="Escribe tu pregunta…" aria-label="Pregunta"/><button type="submit" aria-label="Enviar">→</button></form>
    </section> : null}
    <button className="commerce-chatbot-toggle" type="button" onClick={() => setOpen(value => !value)} aria-expanded={open}><span>✦</span> ¿Necesitas ayuda?</button>
  </div>;
}
