'use client';

import Image from 'next/image';
import {motion, useScroll, useSpring} from 'motion/react';
import {useTranslations} from 'next-intl';
import {useRef} from 'react';

const chapters = [
  {key: 'one', image: '/media/source-02.webp'},
  {key: 'two', image: '/media/source-03.webp'},
  {key: 'three', image: '/media/source-05.webp'},
  {key: 'four', image: '/media/source-12.webp'}
] as const;

export function GenerationalThread() {
  const t = useTranslations('Timeline');
  const root = useRef<HTMLElement>(null);
  const {scrollYProgress} = useScroll({target: root, offset: ['start 70%', 'end 55%']});
  const scaleY = useSpring(scrollYProgress, {stiffness: 90, damping: 25, mass: 0.3});

  return (
    <section ref={root} id="heritage" className="thread-section">
      <header className="thread-heading">
        <p className="eyebrow">{t('eyebrow')}</p>
        <h2>{t('title')}</h2>
        <p>{t('intro')}</p>
      </header>

      <div className="thread-track" aria-hidden="true"><motion.span style={{scaleY}}/></div>
      <div className="thread-chapters">
        {chapters.map((chapter, index) => (
          <motion.article
            className={`thread-chapter ${index % 2 ? 'is-reversed' : ''}`}
            key={chapter.key}
            initial={{opacity: 0, y: 34}}
            whileInView={{opacity: 1, y: 0}}
            viewport={{once: true, amount: 0.12}}
            transition={{duration: 0.85, ease: [0.22, 1, 0.36, 1]}}
          >
            <figure>
              <Image src={chapter.image} fill sizes="(max-width: 768px) 90vw, 42vw" alt=""/>
            </figure>
            <div className="thread-marker"><span>{index + 1}</span></div>
            <div className="thread-copy">
              <p>{t(`${chapter.key}Year`)}</p>
              <h3>{t(`${chapter.key}Title`)}</h3>
              <div/>
              <p>{t(`${chapter.key}Body`)}</p>
            </div>
          </motion.article>
        ))}
      </div>
    </section>
  );
}
