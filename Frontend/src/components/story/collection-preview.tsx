import Image from 'next/image';
import {ArrowUpRight} from 'lucide-react';
import {getTranslations} from 'next-intl/server';
import {Link} from '@/i18n/navigation';

export async function CollectionPreview() {
  const t = await getTranslations('Collection');
  return (
    <section id="collection" className="collection-preview">
      <figure className="collection-main-image">
        <Image src="/media/source-07.webp" fill sizes="(max-width: 768px) 100vw, 56vw" alt={t('imageAlt')}/>
      </figure>
      <div className="collection-copy">
        <p className="eyebrow">{t('eyebrow')}</p>
        <h2>{t('title')}</h2>
        <p>{t('body')}</p>
        <Link href="/catalogo">{t('cta')}<ArrowUpRight size={17} strokeWidth={1.3}/></Link>
      </div>
      <figure className="collection-detail-image">
        <Image src="/media/source-01.webp" fill sizes="(max-width: 768px) 44vw, 22vw" alt=""/>
      </figure>
    </section>
  );
}
