'use client';

import {ArrowRight, ChevronLeft, ChevronRight} from 'lucide-react';
import Image from 'next/image';
import {type CSSProperties, useCallback, useEffect, useRef, useState} from 'react';
import {Link} from '@/i18n/navigation';

const slides = [
  {src: '/media/campaign-christmas-hd.webp', alt: 'Campaña navideña de Ascencio Perú', season: 'christmas'},
  {src: '/media/campaign-halloween-hd.webp', alt: 'Campaña de Halloween de Ascencio Perú', season: 'halloween'},
  {src: '/media/campaign-valentine-hd.webp', alt: 'Campaña de San Valentín de Ascencio Perú', season: 'valentine'},
  {src: '/media/campaign-parents-hd.webp', alt: 'Campaña por el Día de la Madre y el Padre de Ascencio Perú', season: 'parents'},
  {src: '/media/campaign-anniversary-hd.webp', alt: 'Campaña de aniversario de Ascencio Perú', season: 'anniversary'}
] as const;

const campaignCopy = {
  es: [
    {date: 'Hasta el 24 de diciembre', title: 'Muñeco coleccionable\ncon tu compra', mobileTitle: 'Pequeños detalles,\ngrandes corazones', cta: 'Ver colección'},
    {date: 'Hasta el 31 de octubre', title: 'Pequeños sustos\nhechos a mano', mobileTitle: 'La noche más\ntierna del año', cta: 'Ver colección'},
    {date: 'Hasta el 14 de febrero', title: 'Detalles que hablan\ndesde el corazón', mobileTitle: 'Tejido para\ndecir te quiero', cta: 'Ver regalos'},
    {date: 'Hasta el 30 de junio', title: 'Regalos para\nmamá y papá', mobileTitle: 'Para quienes\nlo dieron todo', cta: 'Ver regalos'},
    {date: 'Del 24 al 31 de agosto', title: 'Cuatro generaciones\ntejiendo el Perú', mobileTitle: 'Desde Huancayo,\ncuatro generaciones', cta: 'Nuestra historia'}
  ],
  en: [
    {date: 'Through December 24', title: 'A collectible character\nwith your purchase', mobileTitle: 'Little details,\nbig hearts', cta: 'View collection'},
    {date: 'Through October 31', title: 'Little scares,\nmade by hand', mobileTitle: 'The sweetest night\nof the year', cta: 'View collection'},
    {date: 'Through February 14', title: 'Gifts that speak\nfrom the heart', mobileTitle: 'Made to say\nI love you', cta: 'View gifts'},
    {date: 'Through June 30', title: 'Gifts for\nmum and dad', mobileTitle: 'For those who\ngave us everything', cta: 'View gifts'},
    {date: 'From August 24 to 31', title: 'Four generations\nweaving Peru', mobileTitle: 'From Huancayo,\nfour generations', cta: 'Our story'}
  ]
} as const;

type Phase = 'idle' | 'dark' | 'reveal';

function FallingTitle({text, mobile = false}: {text: string; mobile?: boolean}) {
  let characterIndex = 0;
  const content = text.split('\n').map((line, lineIndex) => (
    <b key={`${line}-${lineIndex}`} aria-hidden="true">
      {Array.from(line).map((character, index) => {
        const order = characterIndex++;
        return (
          <span
            className="falling-letter"
            key={`${character}-${index}`}
            style={{'--char-delay': `${0.16 + order * 0.032}s`} as CSSProperties}
          >
            {character === ' ' ? '\u00a0' : character}
          </span>
        );
      })}
    </b>
  ));

  return mobile
    ? <h2 aria-label={text.replace('\n', ' ')}>{content}</h2>
    : <h1 aria-label={text.replace('\n', ' ')}>{content}</h1>;
}

export function HeroCarousel({locale}: {locale: string}) {
  const [active, setActive] = useState(0);
  const [phase, setPhase] = useState<Phase>('idle');
  const [paused, setPaused] = useState(false);
  const timers = useRef<number[]>([]);
  const touchOrigin = useRef<{x: number; y: number} | null>(null);
  const language = locale === 'es' ? 'es' : 'en';

  const clearTransitionTimers = useCallback(() => {
    timers.current.forEach(window.clearTimeout);
    timers.current = [];
  }, []);

  const showSlide = useCallback((next: number) => {
    if (phase !== 'idle' || next === active) return;
    clearTransitionTimers();
    setPhase('dark');
    timers.current.push(window.setTimeout(() => {
      setActive(next);
      setPhase('reveal');
      timers.current.push(window.setTimeout(() => setPhase('idle'), 1250));
    }, 390));
  }, [active, clearTransitionTimers, phase]);

  useEffect(() => {
    if (paused || phase !== 'idle') return;
    const timer = window.setTimeout(() => showSlide((active + 1) % slides.length), 10000);
    return () => window.clearTimeout(timer);
  }, [active, paused, phase, showSlide]);

  useEffect(() => clearTransitionTimers, [clearTransitionTimers]);

  const slide = slides[active];
  const text = campaignCopy[language][active];

  const handleTouchEnd = (x: number, y: number) => {
    if (!touchOrigin.current) return;
    const deltaX = x - touchOrigin.current.x;
    const deltaY = y - touchOrigin.current.y;
    touchOrigin.current = null;
    if (Math.abs(deltaX) < 42 || Math.abs(deltaX) < Math.abs(deltaY) * 1.15) return;
    showSlide((active + (deltaX < 0 ? 1 : -1) + slides.length) % slides.length);
  };

  return (
    <div
      className={`hero-carousel is-${phase}`}
      data-slide={active}
      data-season={slide.season}
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
      onFocusCapture={() => setPaused(true)}
      onBlurCapture={() => setPaused(false)}
      onTouchStart={(event) => {
        const touch = event.changedTouches[0];
        touchOrigin.current = {x: touch.clientX, y: touch.clientY};
      }}
      onTouchEnd={(event) => {
        const touch = event.changedTouches[0];
        handleTouchEnd(touch.clientX, touch.clientY);
      }}
      onTouchCancel={() => { touchOrigin.current = null; }}
      role="region"
      aria-roledescription="carrusel"
      aria-label="Campañas de temporada"
    >
      <div className="hero-carousel-frame" key={slide.src}>
        <Image src={slide.src} fill priority={active === 0} loading="eager" quality={95} sizes="100vw" alt={slide.alt}/>
      </div>
      <div className="hero-carousel-veil" aria-hidden="true"/>

      <aside className="hero-offer" key={`${slide.season}-${active}`}>
        <time>{text.date}</time>
        <FallingTitle text={text.title}/>
        <FallingTitle text={text.mobileTitle} mobile/>
        <Link href="/catalogo">{text.cta}<ArrowRight size={15}/></Link>
      </aside>

      <div className="hero-carousel-arrows" aria-label="Cambiar campaña">
        <button
          type="button"
          className="hero-carousel-arrow is-previous"
          onClick={() => showSlide((active - 1 + slides.length) % slides.length)}
          aria-label="Mostrar campaña anterior"
        ><ChevronLeft aria-hidden="true"/></button>
        <button
          type="button"
          className="hero-carousel-arrow is-next"
          onClick={() => showSlide((active + 1) % slides.length)}
          aria-label="Mostrar campaña siguiente"
        ><ChevronRight aria-hidden="true"/></button>
      </div>
    </div>
  );
}
