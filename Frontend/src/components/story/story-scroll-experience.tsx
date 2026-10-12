'use client';

import Image from 'next/image';
import {AnimatePresence, motion, useMotionValueEvent, useReducedMotion, useScroll, useTransform} from 'motion/react';
import {type PointerEvent, useRef, useState} from 'react';

const chapters = [
  {
    marker: 'El origen',
    title: 'El conocimiento se convirtió en legado.',
    text: 'La historia de Ascencio Perú nació con el maestro Augusto Ascencio, quien durante décadas perfeccionó el arte del tejido a mano y convirtió su conocimiento en el origen de un legado familiar. Tras su fallecimiento, quedó el desafío de preservar todo lo aprendido y evitar que esa experiencia se perdiera con el tiempo. Por eso, en 2007 decidimos continuar su camino: honrar su enseñanza, perfeccionarla y hacerla nuestra para mantenerla viva en cada prenda.',
    images: [
      {src: '/media/story-origin-augusto.jpg', alt: 'Augusto Ascencio junto a uno de sus tejidos históricos'},
      {src: '/media/story-family-origin.png', alt: 'Familia Ascencio en los Andes peruanos'}
    ],
    layout: 'archive'
  },
  {
    marker: 'El territorio',
    title: 'Un oficio que creció entre comunidades.',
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
    title: 'La calidad no se apura.',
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
    title: 'De Junín a California.',
    text: 'La pandemia, inesperadamente, marcó otro punto de crecimiento. En medio de la incertidumbre realizamos nuestra primera gran exportación a California, confirmando que el tejido peruano nacido en Junín podía encontrar un lugar más allá de nuestras fronteras. Fue un paso decisivo que nos impulsó a seguir creciendo sin perder nuestra esencia.',
    images: [
      {src: '/media/source-12.webp', alt: 'Ascencio Perú presente en una exposición'},
      {src: '/media/source-05.webp', alt: 'Prenda de Ascencio Perú preparada para nuevos mercados'}
    ],
    layout: 'export'
  },
  {
    marker: 'La nueva generación',
    title: 'Aprender, cuidar, transformar.',
    text: 'Con el tiempo, una nueva generación se sumó a esta historia. Hoy, Samy y Jhoseth, nuestros hijos, están al frente del control de calidad y la innovación técnica, combinando lo aprendido durante años con nuevas formas de trabajar. Así, cada pieza conserva el carácter artesanal que nos identifica y, al mismo tiempo, continúa evolucionando.',
    images: [
      {src: '/media/source-11.webp', alt: 'Nueva generación dentro del taller'},
      {src: '/media/source-06.webp', alt: 'Diseño contemporáneo tejido por Ascencio Perú'}
    ],
    layout: 'generation'
  },
  {
    marker: 'El presente',
    title: 'Un legado que sigue tejiéndose.',
    text: 'Hoy nuestras prendas están presentes en espacios como Ruraq Maki, Nuestras Manos y Casacor, donde seguimos uniendo la sabiduría ancestral del telar con el diseño contemporáneo. Porque Ascencio Perú es más que una marca: es un legado vivo que honra a quienes iniciaron el camino y avanza gracias a quienes hoy lo siguen tejiendo.',
    images: [
      {src: '/media/source-07.webp', alt: 'Diseño contemporáneo de Ascencio Perú'},
      {src: '/media/source-01.webp', alt: 'Textil de Ascencio Perú en una composición contemporánea'},
      {src: '/media/source-05.webp', alt: 'Ruana de Ascencio Perú'}
    ],
    layout: 'present'
  }
] as const;

function StoryVisual({chapter, intro = false}: {chapter: (typeof chapters)[number]; intro?: boolean}) {
  const frameRef = useRef<HTMLDivElement>(null);
  const reducedMotion = useReducedMotion();

  const tilt = (event: PointerEvent<HTMLDivElement>) => {
    const frame = frameRef.current;
    if (!frame) return;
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
          animate={intro ? {opacity: 1, y: 0, rotate: imageIndex === 0 ? -2 : 3} : undefined}
          whileInView={intro ? undefined : {opacity: 1, y: 0, rotate: 0}}
          viewport={{once: true, amount: .25}}
          transition={{duration: reducedMotion ? 0 : .85, delay: reducedMotion ? 0 : imageIndex * .12, ease: [.22, 1, .36, 1]}}
          style={{position: 'absolute'}}
        >
          <div className="story-photo-surface">
          <div className={'upright' in image ? `story-photo-upright ${image.upright === 'clockwise' ? 'story-photo-clockwise' : ''}` : 'story-photo-native'}>
          <Image
            src={image.src}
            fill
            sizes="(max-width: 900px) 88vw, 46vw"
            quality={90}
            priority={image.src === '/media/story-origin-augusto.jpg'}
            alt={image.alt}
          />
          </div>
          </div>
          {(chapter.layout === 'archive' || 'caption' in image) && (
            <figcaption className="story-photo-caption">
              {'caption' in image ? image.caption : imageIndex === 0 ? 'Augusto Ascencio · El origen' : 'Los inicios de nuestro legado'}
            </figcaption>
          )}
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
  const [isTravelling, setIsTravelling] = useState(false);
  const {scrollYProgress: narrativeProgress} = useScroll({target: narrativeRef, offset: ['start start', 'end end']});
  const guideStops = [0, .105, .166, .272, .333, .438, .5, .605, .666, .772, .833, .938, 1];
  const guideY = useTransform(narrativeProgress, guideStops, ['-4vh', '-4vh', '8vh', '8vh', '21vh', '21vh', '34vh', '34vh', '47vh', '47vh', '60vh', '60vh', '70vh']);
  const guideX = useTransform(narrativeProgress, guideStops, ['-37vw', '-37vw', '35vw', '35vw', '-37vw', '-37vw', '35vw', '35vw', '-37vw', '-37vw', '35vw', '35vw', '-37vw']);
  const guideRotate = useTransform(narrativeProgress, [0, 1], [-18, 22]);
  const guideOpacity = useTransform(narrativeProgress, [0, .025, .96, 1], [0, 1, 1, 0]);

  useMotionValueEvent(narrativeProgress, 'change', (latest) => {
    const next = Math.max(0, Math.min(chapters.length - 1, Math.floor(latest * chapters.length)));
    const chapterPhase = latest * chapters.length % 1;
    setActive((current) => current === next ? current : next);
    setIsTravelling((current) => current === (chapterPhase > .63) ? current : chapterPhase > .63);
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
              className={`story-chapter ${active % 2 ? 'is-reversed' : ''} ${active === 3 ? 'is-dark' : ''} ${active === 0 ? 'is-first-scene' : ''} ${active === 1 ? 'is-second-scene' : ''} ${active === 2 ? 'is-third-scene' : ''}`}
              key={chapter.marker}
              initial={{opacity: active === 1 ? 1 : 0, y: prefersReducedMotion || active === 1 ? 0 : 44, filter: prefersReducedMotion || active === 1 ? 'none' : 'blur(8px)'}}
              animate={{opacity: 1, y: 0, filter: 'blur(0px)'}}
              exit={{opacity: 1, y: 0, filter: 'blur(0px)'}}
              transition={{duration: prefersReducedMotion ? .01 : .72, ease: [.22, 1, .36, 1]}}
            >
              <StoryVisual chapter={chapter} intro={active <= 2}/>
              <motion.div
                className="story-dialogue"
                initial={active <= 2 && !prefersReducedMotion ? {opacity: 0, scale: .965, y: 24} : false}
                animate={{opacity: 1, scale: 1, y: 0}}
                exit={{opacity: active === 0 ? 1 : 0, scale: 1, y: 0, transition: {duration: prefersReducedMotion ? .01 : .65, delay: 0, ease: 'easeOut'}}}
                transition={{duration: prefersReducedMotion ? .01 : .72, delay: active <= 2 && !prefersReducedMotion ? .72 : 0, ease: [.22, 1, .36, 1]}}
              >
                <motion.article exit={{opacity: 0, transition: {duration: prefersReducedMotion ? .01 : .65, delay: 0}}}>
                {active === 1 && <div className="story-community-heading">
                  <Image className="story-community-mountains" src="/media/story-community-mountains.png" width={2048} height={683} sizes="(max-width: 900px) 90px, 135px" alt=""/>
                  <h2 className="story-community-title"><span>Un oficio que</span>{' '}<span>crece en</span>{' '}<em>comunidad</em></h2>
                  <div className="story-legacy-ornament" aria-hidden="true"><i/><svg viewBox="0 0 32 32" width="22" height="22" fill="none"><path d="M16 2 20 6 16 10 12 6ZM30 16 26 20 22 16 26 12ZM16 30 12 26 16 22 20 26ZM2 16 6 12 10 16 6 20Z" fill="currentColor"/><path d="m16 8 8 8-8 8-8-8Z" stroke="currentColor" strokeWidth="1.7"/><path d="m16 12 4 4-4 4-4-4Z" fill="currentColor"/></svg><i/></div>
                </div>}
                {active === 2 && <div className="story-workshop-heading">
                  <Image className="story-community-mountains" src="/media/story-community-mountains.png" width={2048} height={683} sizes="110px" alt=""/>
                  <h2 className="story-workshop-title"><span>Nuestro pequeño</span>{' '}<em>gran comienzo.</em></h2>
                  <div className="story-legacy-ornament" aria-hidden="true"><i/><svg viewBox="0 0 32 32" width="22" height="22" fill="none"><path d="M16 2 20 6 16 10 12 6ZM30 16 26 20 22 16 26 12ZM16 30 12 26 16 22 20 26ZM2 16 6 12 10 16 6 20Z" fill="currentColor"/><path d="m16 8 8 8-8 8-8-8Z" stroke="currentColor" strokeWidth="1.7"/><path d="m16 12 4 4-4 4-4-4Z" fill="currentColor"/></svg><i/></div>
                </div>}
                  {active === 0 ? <>
                    <h1 className="story-legacy-heading"><span>El legado del maestro</span><strong>Augusto Ascencio</strong></h1>
                    <div className="story-legacy-ornament" aria-hidden="true">
                      <i/>
                      <svg viewBox="0 0 32 32" width="22" height="22" fill="none">
                        <path d="M16 2 20 6 16 10 12 6ZM30 16 26 20 22 16 26 12ZM16 30 12 26 16 22 20 26ZM2 16 6 12 10 16 6 20Z" fill="currentColor"/>
                        <path d="m16 8 8 8-8 8-8-8Z" stroke="currentColor" strokeWidth="1.7"/><path d="m16 12 4 4-4 4-4-4Z" fill="currentColor"/>
                      </svg>
                      <i/>
                    </div>
                    <div className="story-legacy-copy">
                      <TypedStoryText text={chapter.text.split(' Por eso,')[0]} reducedMotion={Boolean(prefersReducedMotion)} delay={1.05}/>
                      <TypedStoryText text={`Por eso,${chapter.text.split(' Por eso,')[1]}`} reducedMotion={Boolean(prefersReducedMotion)} delay={1.05 + chapter.text.split(' Por eso,')[0].length * .006}/>
                    </div>
                  </> :
                  <TypedStoryText text={chapter.text} reducedMotion={Boolean(prefersReducedMotion)} delay={active <= 2 ? 1.05 : .16}/>
                  }
                </motion.article>
            {active === 0 && (
              <motion.div
                className="story-first-mascot"
                key="first-scene-mascot"
                initial={{opacity: 0}}
                animate={{opacity: 1}}
                transition={{duration: prefersReducedMotion ? .01 : .45, delay: prefersReducedMotion ? 0 : .5}}
                exit={{opacity: 1, transition: {duration: 0, delay: 0}}}
                aria-label="Alpaca saludando y presentando la historia"
              >
                <motion.div
                  className="story-first-mascot-rise"
                  initial={{y: prefersReducedMotion ? '10%' : '105%', rotate: prefersReducedMotion ? 0 : 7}}
                  animate={{y: '10%', rotate: 0}}
                  exit={{y: prefersReducedMotion ? '10%' : '105%', rotate: 0, opacity: prefersReducedMotion ? 0 : 1, transition: {duration: prefersReducedMotion ? .01 : .85, delay: 0, ease: [.4, 0, .8, .2]}}}
                  transition={{duration: prefersReducedMotion ? .01 : 1.05, delay: prefersReducedMotion ? 0 : .5, ease: [.2, .82, .2, 1]}}
                >
                  <div className="story-first-mascot-facing">
                  <Image
                    src="/media/mascot-narrating.png"
                    width={1254}
                    height={1254}
                    sizes="(max-width: 900px) 245px, 400px"
                    alt=""
                  />
                  </div>
                </motion.div>
              </motion.div>
            )}
              </motion.div>
          {active === 1 && (
            <motion.div
              className="story-second-mascot"
              initial={{y: prefersReducedMotion ? 0 : '-115%', opacity: prefersReducedMotion ? 0 : 1}}
              animate={{y: 0, opacity: 1}}
              exit={{y: prefersReducedMotion ? 0 : '-115%', opacity: prefersReducedMotion ? 0 : 1, transition: {duration: prefersReducedMotion ? .01 : .85, delay: 0}}}
              transition={{duration: prefersReducedMotion ? .01 : 1.1, delay: prefersReducedMotion ? 0 : .15, ease: [.2, .82, .2, 1]}}
              aria-label="Alpaca entrando desde arriba para contar nuestra historia en comunidad"
            >
              <Image src="/media/mascot-upside-down.png" width={1152} height={1390} sizes="(max-width: 900px) 180px, 330px" alt=""/>
            </motion.div>
          )}
          {active === 2 && (
            <motion.div
              className="story-third-mascot"
              initial={{opacity: prefersReducedMotion ? 1 : 0, y: prefersReducedMotion ? 0 : 120, scale: .94}}
              animate={{opacity: 1, y: 0, scale: 1}}
              exit={{opacity: 0, y: prefersReducedMotion ? 0 : 120, transition: {duration: prefersReducedMotion ? .01 : .7, ease: [.4, 0, .8, .2]}}}
              transition={{duration: prefersReducedMotion ? 0 : .95, delay: prefersReducedMotion ? 0 : .45, ease: [.22, 1, .36, 1]}}
              aria-label="Alpaca narrando entre las fotografías del taller y el globo de texto"
            >
              <Image src="/media/mascot-workshop-cheerful.png" width={1191} height={1320} sizes="(max-width: 900px) 150px, 30vw" alt=""/>
            </motion.div>
          )}
          {active > 2 && (
            <motion.div
              className={`story-mascot ${isTravelling ? 'is-travelling' : 'is-narrating'}`}
              style={{x: guideX, y: guideY, rotate: guideRotate, opacity: guideOpacity}}
              aria-label={isTravelling ? 'Alpaca deslizándose hacia el siguiente capítulo' : 'Alpaca narrando la historia'}
            >
              <motion.div
                initial={false}
                exit={{y: prefersReducedMotion ? 0 : '110vh', opacity: prefersReducedMotion ? 0 : 1, transition: {duration: prefersReducedMotion ? .01 : .85, delay: 0, ease: [.4, 0, .8, .2]}}}
              >
              <AnimatePresence mode="wait" initial={false}>
                <motion.div
                  className="story-mascot-pose"
                  key={isTravelling ? 'sliding' : 'narrating'}
                  initial={{opacity: 0, scale: .88}}
                  animate={{opacity: 1, scale: 1}}
                  exit={{opacity: 0, scale: .92}}
                  transition={{duration: .25, ease: 'easeOut'}}
                >
                  <Image
                    src={isTravelling ? '/media/mascot-sliding.png' : '/media/mascot-narrating.png'}
                    width={1254}
                    height={1254}
                    sizes="(max-width: 900px) 110px, 180px"
                    alt=""
                  />
                </motion.div>
              </AnimatePresence>
              </motion.div>
            </motion.div>
          )}
            </motion.section>
          </AnimatePresence>
          <div className="story-stage-progress" aria-hidden="true"><motion.i style={{scaleX: narrativeProgress}}/></div>
        </div>
      </div>

    </main>
  );
}
