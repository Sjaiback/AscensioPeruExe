import {ArrowRight} from 'lucide-react';
import type {Metadata} from 'next';
import {ShowroomPhoto} from '@/components/home/showroom-photo';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {Link} from '@/i18n/navigation';
import {showroomCopy, showroomCover, showroomOpening, showroomPath} from '@/lib/showroom';
import './about.css';

type Props = {params: Promise<{locale: string}>};

const copy = {
  es: {
    title: 'Acerca de nosotros',
    intro: 'Somos Ascencio Perú, un taller familiar de Huancayo. Tejemos prendas y piezas para el hogar en alpaca y otras fibras.',
    craft: 'Conoce nuestro oficio',
    showroom: 'Ver nuestro showroom'
  },
  en: {
    title: 'About us',
    intro: 'We are Ascencio Perú, a family workshop in Huancayo. We weave clothing and homewares in alpaca and other fibres.',
    craft: 'Discover our craft',
    showroom: 'Explore our showroom'
  },
  it: {
    title: 'Chi siamo',
    intro: 'Siamo Ascencio Perú, un laboratorio a conduzione familiare a Huancayo. Tessiamo abiti e articoli per la casa in alpaca e altre fibre.',
    craft: 'Scopri il nostro mestiere',
    showroom: 'Scopri il nostro showroom'
  },
  fr: {
    title: 'À propos de nous',
    intro: 'Ascencio Perú est un atelier familial de Huancayo. Nous tissons des vêtements et des pièces pour la maison en alpaga et autres fibres.',
    craft: 'Découvrir notre savoir-faire',
    showroom: 'Découvrir notre showroom'
  },
  pl: {
    title: 'O nas',
    intro: 'Ascencio Perú to rodzinna pracownia w Huancayo. Tkamy odzież i tekstylia domowe z włókna alpaki i innych włókien.',
    craft: 'Poznaj nasze rzemiosło',
    showroom: 'Zobacz nasz showroom'
  }
};

export async function generateMetadata({params}: Props): Promise<Metadata> {
  const locale = await prepareLocalizedPage(params);
  return {title: copy[locale].title, description: copy[locale].intro};
}

export default async function AboutPage({params}: Props) {
  const locale = await prepareLocalizedPage(params);
  const labels = copy[locale];
  const showroom = showroomCopy(locale);

  return (
    <>
      <SiteHeader/>
      <main className="ascencio-about">
        <section className="about-feature" aria-labelledby="about-title">
          <div className="about-copy">
            <h1 id="about-title">{labels.title}</h1>
            <p>{labels.intro}</p>
            <Link href="/oficio" className="about-link">{labels.craft}<ArrowRight size={16} aria-hidden="true"/></Link>
          </div>
          <ShowroomPhoto image={showroomOpening} alt={showroom.openingAlt}
            sizes="(max-width: 720px) 92vw, (max-width: 1450px) 54vw, 720px" priority/>
        </section>
        <section className="about-feature about-feature-showroom" aria-labelledby="about-showroom">
          <div className="about-copy">
            <h2 id="about-showroom">{showroom.heading}</h2>
            <p>{showroom.summary}</p>
            <Link href={showroomPath} className="about-link">{labels.showroom}<ArrowRight size={16} aria-hidden="true"/></Link>
          </div>
          <ShowroomPhoto image={showroomCover} alt={showroom.coverAlt}
            sizes="(max-width: 720px) 92vw, (max-width: 1450px) 54vw, 720px"/>
        </section>
      </main>
      <SiteFooter/>
    </>
  );
}
