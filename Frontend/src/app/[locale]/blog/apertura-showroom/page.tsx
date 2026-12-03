import type {Metadata} from 'next';
import {ArrowLeft, ArrowRight} from 'lucide-react';
import {SiteHeader} from '@/components/navigation/site-header';
import {SiteFooter} from '@/components/layout/site-footer';
import {ShowroomPhoto} from '@/components/home/showroom-photo';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {Link} from '@/i18n/navigation';
import {showroomCopy, showroomCover, showroomOpening, showroomScenes} from '@/lib/showroom';
import './showroom.css';

type Props = {params: Promise<{locale: string}>};

export async function generateMetadata({params}: Props): Promise<Metadata> {
  const {locale} = await params;
  const copy = showroomCopy(locale);
  return {title: copy.heading, description: copy.introduction};
}

export default async function ShowroomPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(params);
  const copy = showroomCopy(locale);
  return (
    <>
      <SiteHeader/>
      <main className="showroom-page">
        <section className="wrap showroom-shell showroom-hero" aria-labelledby="showroom-title">
          <div className="showroom-intro">
            <Link href="/blog" className="showroom-back">
              <ArrowLeft size={15} aria-hidden="true"/>{copy.back}
            </Link>
            <h1 id="showroom-title">{copy.heading}</h1>
            <p>{copy.introduction}</p>
            <Link href="/contacto" className="showroom-button">
              {copy.contact}<ArrowRight size={17} aria-hidden="true"/>
            </Link>
          </div>
          <ShowroomPhoto className="showroom-cover" image={showroomCover}
            alt={copy.coverAlt} sizes="(max-width: 720px) 100vw, (max-width: 1450px) 59vw, 826px"
            priority/>
        </section>

        <section className="showroom-tour" aria-labelledby="showroom-tour">
          <div className="wrap showroom-shell">
            <h2 id="showroom-tour">{copy.tour}</h2>
            <div className="showroom-photos" role="region" aria-labelledby="showroom-tour" tabIndex={0}>
              {showroomScenes.map((image, index) => (
                <figure key={image.src}>
                  <ShowroomPhoto image={image} alt={copy.scenes[index]}
                    sizes="(max-width: 720px) 80vw, (max-width: 1450px) 31vw, 440px"/>
                </figure>
              ))}
            </div>
          </div>
        </section>

        <section className="showroom-opening" aria-labelledby="showroom-opening">
          <div className="wrap showroom-shell showroom-opening-layout">
            <div className="showroom-opening-copy">
              <h2 id="showroom-opening">{copy.opening}</h2>
              <p>{copy.openingDescription}</p>
              <ShowroomPhoto image={showroomOpening} alt={copy.openingAlt}
                sizes="(max-width: 720px) 90vw, (max-width: 1450px) 48vw, 620px"/>
            </div>
            <video className="showroom-video" width={478} height={850} aria-label={copy.video}
              controls playsInline preload="none" poster="/media/showroom/video-portada.webp">
              <source src="/media/showroom/apertura.mp4" type="video/mp4"/>
              <track kind="captions" src="/media/showroom/apertura-es.vtt" srcLang="es" label="Español"/>
              <a href="/media/showroom/apertura.mp4">{copy.video}</a>
            </video>
          </div>
        </section>
      </main>
      <SiteFooter/>
    </>
  );
}
