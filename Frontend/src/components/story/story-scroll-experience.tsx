'use client';

import Image from 'next/image';
import {AnimatePresence, motion, useMotionValueEvent, useReducedMotion, useScroll} from 'motion/react';
import {type PointerEvent, useRef, useState} from 'react';

const chapters = [
  {
    marker: 'El origen',
    heading: ['El legado del maestro', 'Augusto Ascencio'],
    text: 'La historia de Ascencio Perú nació con el maestro Augusto Ascencio, quien durante décadas perfeccionó el arte del tejido a mano y convirtió su conocimiento en el origen de un legado familiar. Tras su fallecimiento, quedó el desafío de preservar todo lo aprendido y evitar que esa experiencia se perdiera con el tiempo. Por eso, en 2007 decidimos continuar su camino: honrar su enseñanza, perfeccionarla y hacerla nuestra para mantenerla viva en cada prenda.',
    images: [
      {src: '/media/story-origin-augusto.jpg', alt: 'Augusto Ascencio junto a uno de sus tejidos históricos', caption: 'Augusto Ascencio · El origen'},
      {src: '/media/story-family-origin.png', alt: 'Familia Ascencio en los Andes peruanos', caption: 'Los inicios de nuestro legado'}
    ],
    layout: 'archive'
  },
  {
    marker: 'El territorio',
    heading: ['Un oficio que crece en', 'comunidad'],
    text: 'Ese compromiso nos llevó a comunidades como Huaylay, Morococha y Huaychao, donde trabajamos junto a talleres locales para recuperar y elevar la calidad de cada tejido. Hilo a hilo, fuimos perfeccionando procesos hasta lograr prendas capaces de cruzar fronteras y llegar a ferias en Canadá. Más que una decisión de negocio, fue nuestra forma de mantener vivo lo que Augusto nos enseñó.',
    images: [
      {src: '/media/story-community-huallay.png', alt: 'Encuentro comunitario en Huayllay', caption: 'Compartiendo nuestro oficio en Huayllay'},
      {src: '/media/story-community-training.png', alt: 'Encuentro de capacitación textil', caption: 'Aprender para seguir creciendo', upright: true},
      {src: '/media/story-community-group.png', alt: 'Artesanos reunidos en una capacitación', caption: 'Un legado que se comparte', upright: 'clockwise'}
    ],
    layout: 'community'
  },
  {
    marker: 'El taller',
    heading: ['Nuestro pequeño', 'gran comienzo.'],
    text: 'Empezamos en un taller pequeño, con manos pacientes y una idea sencilla: la calidad no se apura. Cada prenda fue hablando por nosotros y, poco a poco, los pedidos comenzaron a crecer. Con ellos también creció la familia dentro del proyecto, fortaleciendo un oficio que ya empezaba a convertirse en legado.',
    images: [
      {src: '/media/story-workshop-beginnings.png', alt: 'Los primeros tejidos en el pequeño taller familiar', caption: 'Donde todo empezó'},
      {src: '/media/story-workshop-family.png', alt: 'Padre e hijo compartiendo el oficio junto al telar', caption: 'Un oficio que se aprende en familia'},
      {src: '/media/story-workshop-fair.png', alt: 'Demostración del tejido en telar durante una feria', caption: 'Nuestro taller, abierto al mundo', upright: true}
    ],
    layout: 'atelier'
  },
  {
    marker: 'El mundo',
    heading: ['De Junín a', 'California.'],
    text: 'La pandemia, inesperadamente, marcó otro punto de crecimiento. En medio de la incertidumbre realizamos nuestra primera gran exportación a California, confirmando que el tejido peruano nacido en Junín podía encontrar un lugar más allá de nuestras fronteras. Fue un paso decisivo que nos impulsó a seguir creciendo sin perder nuestra esencia.',
    images: [
      {src: '/media/source-12.webp', alt: 'Ascencio Perú presente en una exposición', caption: 'Ascencio Perú en exposición'},
      {src: '/media/source-05.webp', alt: 'Prenda de Ascencio Perú preparada para nuevos mercados', caption: 'Una ruana tejida en el taller'}
    ],
    layout: 'export'
  },
  {
    marker: 'La nueva generación',
    heading: ['Aprender, cuidar,', 'transformar.'],
    text: 'Con el tiempo, una nueva generación se sumó a esta historia. Hoy, Samy y Jhoseth, nuestros hijos, están al frente del control de calidad y la innovación técnica, combinando lo aprendido durante años con nuevas formas de trabajar. Así, cada pieza conserva el carácter artesanal que nos identifica y, al mismo tiempo, continúa evolucionando.',
    images: [
      {src: '/media/source-11.webp', alt: 'Nueva generación dentro del taller', caption: 'Una nueva generación en el taller'},
      {src: '/media/source-06.webp', alt: 'Diseño contemporáneo tejido por Ascencio Perú', caption: 'Tejido artesanal contemporáneo'}
    ],
    layout: 'generation'
  },
  {
    marker: 'El presente',
    heading: ['Un legado que', 'sigue tejiéndose.'],
    text: 'Hoy nuestras prendas están presentes en espacios como Ruraq Maki, Nuestras Manos y Casacor, donde seguimos uniendo la sabiduría ancestral del telar con el diseño contemporáneo. Porque Ascencio Perú es más que una marca: es un legado vivo que honra a quienes iniciaron el camino y avanza gracias a quienes hoy lo siguen tejiendo.',
    images: [
      {src: '/media/source-07.webp', alt: 'Diseño contemporáneo de Ascencio Perú', caption: 'Prenda de la colección Ascencio'},
      {src: '/media/source-01.webp', alt: 'Textil de Ascencio Perú en una composición contemporánea', caption: 'Pañuelo tejido'},
      {src: '/media/source-05.webp', alt: 'Ruana de Ascencio Perú', caption: 'Ruana Ascencio'}
    ],
    layout: 'present'
  }
] as const;

const storyEase = [.22, 1, .36, 1] as const;

const narratorPoses = [
  {src: '/media/mascot-narrating.png', width: 1254, height: 1254, position: 'story-first-mascot'},
  {src: '/media/mascot-upside-down.png', width: 1152, height: 1390, position: 'story-second-mascot'},
  {src: '/media/mascot-workshop-cheerful.png', width: 1191, height: 1320, position: 'story-third-mascot'},
  {src: '/media/mascot-story-export.webp', width: 520, height: 575, position: 'story-later-mascot story-mascot-export'},
  {src: '/media/mascot-story-generation.webp', width: 520, height: 602, position: 'story-later-mascot story-mascot-generation'},
  {src: '/media/mascot-story-present.webp', width: 520, height: 599, position: 'story-later-mascot story-mascot-present'}
];

function StoryNarrator({chapterIndex}: {chapterIndex: number}) {
  const reducedMotion = useReducedMotion();
  const {position, ...pose} = narratorPoses[chapterIndex] ?? narratorPoses[0];
  const entersFromTop = chapterIndex === 1 || chapterIndex === 4;
  const entranceOffset = entersFromTop ? '-105%' : '105%';

  return (
    <div className={`story-narrator ${position}`} aria-hidden="true">
      <div className="story-narrator-window">
        <motion.div
          className="story-narrator-entry"
          initial={reducedMotion ? false : {opacity: 0, y: entranceOffset, rotate: entersFromTop ? -7 : 7}}
          animate={{opacity: 1, y: 0, rotate: 0}}
          exit={{opacity: 0, y: reducedMotion ? 0 : entranceOffset, transition: {duration: reducedMotion ? 0 : .45, ease: storyEase}}}
          transition={{duration: reducedMotion ? 0 : 1.05, delay: reducedMotion ? 0 : .28, ease: storyEase}}
        >
          <Image {...pose} sizes="(max-width: 900px) 220px, 360px" alt=""/>
        </motion.div>
      </div>
    </div>
  );
}

function StoryOrnament() {
  return (
    <div className="story-legacy-ornament" aria-hidden="true">
      <i/>
      <svg viewBox="0 0 32 32" width="22" height="22" fill="none">
        <path d="M16 2 20 6 16 10 12 6ZM30 16 26 20 22 16 26 12ZM16 30 12 26 16 22 20 26ZM2 16 6 12 10 16 6 20Z" fill="currentColor"/>
        <path d="m16 8 8 8-8 8-8-8Z" stroke="currentColor" strokeWidth="1.7"/>
        <path d="m16 12 4 4-4 4-4-4Z" fill="currentColor"/>
      </svg>
      <i/>
    </div>
  );
}

function StoryVisual({chapter}: {chapter: (typeof chapters)[number]}) {
  const frameRef = useRef<HTMLDivElement>(null);
  const reducedMotion = useReducedMotion();

  const tilt = (event: PointerEvent<HTMLDivElement>) => {
    const frame = frameRef.current;
    if (!frame || reducedMotion || event.pointerType !== 'mouse') return;
    const bounds = frame.getBoundingClientRect();
    const x = (event.clientX - bounds.left) / bounds.width - .5;
    const y = (event.clientY - bounds.top) / bounds.height - .5;
    frame.style.setProperty('--story-rx', `${-y * 4}deg`);
    frame.style.setProperty('--story-ry', `${x * 5}deg`);
  };

  const resetTilt = () => {
    frameRef.current?.style.removeProperty('--story-rx');
    frameRef.current?.style.removeProperty('--story-ry');
  };

  return (
    <motion.div
      className={`story-visual story-visual-${chapter.layout}`}
      ref={frameRef}
      exit={{opacity: 0, transition: {duration: reducedMotion ? .01 : .65, delay: 0, ease: 'easeOut'}}}
      onPointerMove={tilt}
      onPointerLeave={resetTilt}
    >
      {chapter.images.map((image, imageIndex) => (
        <motion.figure
          className={`story-image story-image-${imageIndex + 1}`}
          key={image.src}
          initial={{opacity: reducedMotion ? 1 : 0, y: reducedMotion ? 0 : 44 + imageIndex * 12, rotate: reducedMotion ? 0 : imageIndex % 2 ? 2 : -2}}
          animate={{opacity: 1, y: 0, rotate: imageIndex % 2 ? 3 : -2}}
          transition={{duration: reducedMotion ? 0 : .85, delay: reducedMotion ? 0 : imageIndex * .12, ease: storyEase}}
          style={{position: 'absolute'}}
        >
          <div className="story-photo-surface">
            <div className={'upright' in image ? `story-photo-upright ${image.upright === 'clockwise' ? 'story-photo-clockwise' : ''}` : 'story-photo-native'}>
              <Image src={image.src} fill sizes="(max-width: 900px) 88vw, 46vw" quality={90}
                priority={image.src === '/media/story-origin-augusto.jpg'} alt={image.alt}/>
            </div>
          </div>
          <figcaption className="story-photo-caption">{image.caption}</figcaption>
        </motion.figure>
      ))}
    </motion.div>
  );
}

function TypedStoryText({text, reducedMotion, delay = .16}: {text: string; reducedMotion: boolean; delay?: number}) {
  const withoutAnimation = reducedMotion;
  return (
    <motion.p
      className="story-chapter-text"
      initial="hidden"
      animate="visible"
      variants={{
        hidden: {},
        visible: {transition: {delayChildren: withoutAnimation ? 0 : delay, staggerChildren: withoutAnimation ? 0 : .006}}
      }}
    >
      <span className="sr-only">{text}</span>
      {text.split(' ').map((word, wordIndex) => (
        <span className="story-typed-word" aria-hidden="true" key={`${word}-${wordIndex}`}>
          {Array.from(word).map((character, characterIndex) => (
            <motion.span
              className="story-typed-character"
              key={`${character}-${characterIndex}`}
              variants={{
                hidden: {opacity: withoutAnimation ? 1 : 0, y: withoutAnimation ? 0 : -9, filter: withoutAnimation ? 'none' : 'blur(2px)'},
                visible: {opacity: 1, y: 0, filter: 'blur(0px)', transition: {duration: withoutAnimation ? 0 : .22}}
              }}
            >
              {character}
            </motion.span>
          ))}
        </span>
      ))}
    </motion.p>
  );
}

export function StoryScrollExperience() {
  const narrativeRef = useRef<HTMLDivElement>(null);
  const prefersReducedMotion = useReducedMotion();
  const [active, setActive] = useState(0);
  const [backgroundReady, setBackgroundReady] = useState(false);
  const {scrollYProgress: narrativeProgress} = useScroll({target: narrativeRef, offset: ['start start', 'end end']});

  useMotionValueEvent(narrativeProgress, 'change', (latest) => {
    const next = Math.max(0, Math.min(chapters.length - 1, Math.floor(latest * chapters.length)));
    setActive((current) => current === next ? current : next);
  });

  const chapter = chapters[active];

  return (
    <main className="story-experience">
      <div className="story-narrative" id="story-narrative" ref={narrativeRef}>
        <div className="story-narrative-stage">
          <motion.div
            className="story-background-reveal"
            aria-hidden="true"
            initial={{opacity: 0}}
            animate={{opacity: backgroundReady ? 1 : 0}}
            transition={{duration: prefersReducedMotion ? 0 : 1.8, ease: [.22, 1, .36, 1]}}
          >
            <Image src="/media/story-andes-background.png" alt="" fill sizes="100vw" priority onLoad={() => setBackgroundReady(true)}/>
          </motion.div>
          {/* Exit the entire scene before mounting the next one, including its mascot. */}
          <AnimatePresence mode="wait">
            <motion.section
              className={`story-chapter ${active % 2 ? 'is-reversed' : ''} ${active === 3 ? 'is-dark' : ''} ${active === 0 ? 'is-first-scene' : ''} ${active === 1 ? 'is-second-scene' : ''} ${active === 2 ? 'is-third-scene' : ''} ${active > 2 ? 'is-later-scene' : ''}`}
              key={chapter.marker}
              initial={{opacity: active === 1 ? 1 : 0, y: prefersReducedMotion || active === 1 ? 0 : 44, filter: prefersReducedMotion || active === 1 ? 'none' : 'blur(8px)'}}
              animate={{opacity: 1, y: 0, filter: 'blur(0px)'}}
              exit={{opacity: 1, y: 0, filter: 'blur(0px)'}}
              transition={{duration: prefersReducedMotion ? .01 : .72, ease: [.22, 1, .36, 1]}}
            >
              <StoryVisual chapter={chapter}/>
              <motion.div
                className="story-dialogue"
                initial={prefersReducedMotion ? false : {opacity: 0, scale: .965, y: 24}}
                animate={{opacity: 1, scale: 1, y: 0}}
                exit={{opacity: active === 0 ? 1 : 0, scale: 1, y: 0, transition: {duration: prefersReducedMotion ? .01 : .65, delay: 0, ease: 'easeOut'}}}
                transition={{duration: prefersReducedMotion ? 0 : .72, delay: prefersReducedMotion ? 0 : .24, ease: storyEase}}
              >
                <motion.article tabIndex={0} exit={{opacity: 0, transition: {duration: prefersReducedMotion ? .01 : .65, delay: 0}}}>
                  <div className="story-community-heading">
                    <Image className="story-community-mountains" src="/media/story-community-mountains.png"
                      width={2048} height={683} sizes="(max-width: 900px) 90px, 135px" alt=""/>
                    {active === 0
                      ? <h1 className="story-community-title"><span>{chapter.heading[0]}</span>{' '}<em>{chapter.heading[1]}</em></h1>
                      : <h2 className="story-community-title"><span>{chapter.heading[0]}</span>{' '}<em>{chapter.heading[1]}</em></h2>}
                    <StoryOrnament/>
                  </div>
                  {active === 0 ? (
                    <div className="story-legacy-copy">
                      <TypedStoryText text={chapter.text.split(' Por eso,')[0]} reducedMotion={Boolean(prefersReducedMotion)} delay={.45}/>
                      <TypedStoryText text={'Por eso,' + chapter.text.split(' Por eso,')[1]} reducedMotion={Boolean(prefersReducedMotion)}
                        delay={.45 + chapter.text.split(' Por eso,')[0].length * .006}/>
                    </div>
                  ) : (
                    <TypedStoryText text={chapter.text} reducedMotion={Boolean(prefersReducedMotion)} delay={.45}/>
                  )}
                </motion.article>
                {active === 0 && <StoryNarrator chapterIndex={active}/>}
              </motion.div>
              {active > 0 && <StoryNarrator chapterIndex={active}/>}
            </motion.section>
          </AnimatePresence>
          <div className="story-stage-progress" aria-hidden="true"><motion.i style={{scaleX: narrativeProgress}}/></div>
        </div>
      </div>

    </main>
  );
}
