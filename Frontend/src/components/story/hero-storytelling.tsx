'use client';

import Image from 'next/image';
import {ArrowDownRight} from 'lucide-react';
import {motion, useScroll, useTransform} from 'motion/react';
import {useTranslations} from 'next-intl';
import {useRef} from 'react';
import {Link} from '@/i18n/navigation';

export function HeroStorytelling() {
  const t = useTranslations('Hero');
  const root = useRef<HTMLElement>(null);
  const {scrollYProgress} = useScroll({target: root, offset: ['start start', 'end start']});
  const imageY = useTransform(scrollYProgress, [0, 1], ['0%', '12%']);
  const copyY = useTransform(scrollYProgress, [0, 0.75], ['0%', '18%']);
  const opacity = useTransform(scrollYProgress, [0, 0.72], [1, 0]);

  return (
    <section ref={root} id="top" className="hero-story" aria-labelledby="hero-title">
      <div className="hero-sticky">
        <motion.div className="hero-image" style={{y: imageY}}>
          <Image
            src="/media/source-03.webp"
            alt={t('imageAlt')}
            fill
            priority
            sizes="100vw"
          />
        </motion.div>
        <div className="hero-shade"/>
        <motion.div className="hero-copy" style={{y: copyY, opacity}}>
          <p className="eyebrow hero-eyebrow">{t('eyebrow')}</p>
          <h1 id="hero-title"><span>{t('titleA')}</span><em>{t('titleB')}</em></h1>
          <div className="hero-copy-footer">
            <p>{t('intro')}</p>
            <Link href="/historia">{t('cta')}<ArrowDownRight size={17} strokeWidth={1.3}/></Link>
          </div>
        </motion.div>
        <motion.p className="hero-scroll-note" style={{opacity}}>{t('scroll')}</motion.p>
      </div>
    </section>
  );
}
