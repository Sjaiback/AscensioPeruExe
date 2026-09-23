'use client';

import Image from 'next/image';
import {AnimatePresence, motion, type MotionStyle, useMotionValueEvent, useReducedMotion, useScroll, useSpring, useTransform} from 'motion/react';
import {type PointerEvent, useRef, useState} from 'react';

const chapters = [
  {
    marker: 'El origen',
    title: 'El conocimiento se convirtió en legado.',
    text: 'La historia de Ascencio Perú nació con el maestro Augusto Ascencio, quien durante décadas perfeccionó el arte del tejido a mano y convirtió su conocimiento en el origen de un legado familiar. Tras su fallecimiento, quedó el desafío de preservar todo lo aprendido y evitar que esa experiencia se perdiera con el tiempo. Por eso, en 2007 decidimos continuar su camino: honrar su enseñanza, perfeccionarla y hacerla nuestra para mantenerla viva en cada prenda.',
    images: [
      {src: '/media/source-15.webp', alt: 'Archivo familiar de Ascencio Perú'},
      {src: '/media/source-11.webp', alt: 'Maestro tejedor en el taller'},
      {src: '/media/source-03.webp', alt: 'Detalle del oficio en el telar'},
      {src: '/media/source-02.webp', alt: 'Trabajo artesanal en los Andes'},
      {src: '/media/source-07.webp', alt: 'Prenda terminada de Ascencio Perú'}
    ],
    layout: 'archive'
  },
  {
    marker: 'El territorio',
    title: 'Un oficio que creció entre comunidades.',
    text: 'Ese compromiso nos llevó a comunidades como Huaylay, Morococha y Huaychao, donde trabajamos junto a talleres locales para recuperar y elevar la calidad de cada tejido. Hilo a hilo, fuimos perfeccionando procesos hasta lograr prendas capaces de cruzar fronteras y llegar a ferias en Canadá. Más que una decisión de negocio, fue nuestra forma de mantener vivo lo que Augusto nos enseñó.',
    images: [
      {src: '/media/source-02.webp', alt: 'Trabajo textil en las comunidades de Junín'},
      {src: '/media/source-03.webp', alt: 'Artesano trabajando en el telar'}
    ],
    layout: 'duet'
  },
  {
    marker: 'El taller',
    title: 'La calidad no se apura.',
    text: 'Empezamos en un taller pequeño, con manos pacientes y una idea sencilla: la calidad no se apura. Cada prenda fue hablando por nosotros y, poco a poco, los pedidos comenzaron a crecer. Con ellos también creció la familia dentro del proyecto, fortaleciendo un oficio que ya empezaba a convertirse en legado.',
    images: [
      {src: '/media/source-03.webp', alt: 'Detalle del trabajo en telar'},
      {src: '/media/source-11.webp', alt: 'Interior del taller Ascencio Perú'},
      {src: '/media/source-07.webp', alt: 'Prenda terminada dentro del taller'}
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

function StoryVisual({chapter, motionStyle}: {chapter: (typeof chapters)[number]; motionStyle?: MotionStyle}) {
  const frameRef = useRef<HTMLDivElement>(null);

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
      onPointerMove={tilt}
      onPointerLeave={resetTilt}
      style={motionStyle}
    >
      {chapter.images.map((image, imageIndex) => (
        <motion.figure
          className={`story-image story-image-${imageIndex + 1}`}
          key={image.src}
          initial={{opacity: 0, y: 44 + imageIndex * 12, rotate: imageIndex % 2 ? 2 : -2}}
          whileInView={{opacity: 1, y: 0, rotate: 0}}
          viewport={{once: true, amount: .25}}
          transition={{duration: .85, delay: imageIndex * .12, ease: [.22, 1, .36, 1]}}
          style={{position: 'absolute'}}
        >
          <Image
            src={image.src}
            fill
            sizes="(max-width: 900px) 88vw, 46vw"
            quality={90}
            priority={image.src === '/media/source-15.webp'}
            alt={image.alt}
          />
        </motion.figure>
      ))}
    </motion.div>
  );
}

function TypedStoryText({text, reducedMotion, reveal = true}: {text: string; reducedMotion: boolean; reveal?: boolean}) {
  return (
    <motion.p
      className="story-chapter-text"
      initial="hidden"
      animate={reveal ? 'visible' : 'hidden'}
      variants={{
        hidden: {},
        visible: {transition: {delayChildren: reducedMotion ? 0 : .16, staggerChildren: reducedMotion ? 0 : .006}}
      }}
    >
      {text.split(' ').map((word, wordIndex) => (
        <span className="story-typed-word" key={`${word}-${wordIndex}`}>
          {Array.from(word).map((character, characterIndex) => (
            <motion.span
              className="story-typed-character"
              key={`${character}-${characterIndex}`}
              variants={{
                hidden: {opacity: reducedMotion ? 1 : 0, y: reducedMotion ? 0 : -9, filter: reducedMotion ? 'none' : 'blur(2px)'},
                visible: {opacity: 1, y: 0, filter: 'blur(0px)', transition: {duration: reducedMotion ? 0 : .22}}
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
  const rootRef = useRef<HTMLElement>(null);
  const narrativeRef = useRef<HTMLDivElement>(null);
  const prefersReducedMotion = useReducedMotion();
  const [active, setActive] = useState(0);
  const [isTravelling, setIsTravelling] = useState(false);
  const [firstDialogueReady, setFirstDialogueReady] = useState(false);
  const {scrollYProgress} = useScroll({target: rootRef, offset: ['start start', 'end end']});
  const {scrollYProgress: narrativeProgress} = useScroll({target: narrativeRef, offset: ['start start', 'end end']});
  const progress = useSpring(scrollYProgress, {stiffness: 90, damping: 24, mass: .35});
  const heroY = useTransform(progress, [0, .14], [0, prefersReducedMotion ? 0 : -90]);
  const heroScale = useTransform(progress, [0, .14], [1, prefersReducedMotion ? 1 : .965]);
  const heroOpacity = useTransform(progress, [0, .055, .12], [1, .72, 0]);
  const firstCollageOpacity = useTransform(narrativeProgress, [0, .155], [1, 1]);
  const firstCollageY = useTransform(narrativeProgress, [0, .025], [0, 0]);
  const firstMascotOpacity = useTransform(narrativeProgress, [0, .045, .068], [0, 0, 1]);
  const firstMascotY = useTransform(narrativeProgress, [0, .045, .074], ['105%', '105%', '10%']);
  const firstDialogueOpacity = useTransform(narrativeProgress, [0, .077, .105], [0, 0, 1]);
  const firstDialogueY = useTransform(narrativeProgress, [0, .077, .105], [26, 26, 0]);
  const firstDialogueScale = useTransform(narrativeProgress, [0, .077, .105], [.965, .965, 1]);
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
    if (latest >= .095) setFirstDialogueReady(true);
  });

  const chapter = chapters[active];

  return (
    <main className="story-experience" ref={rootRef}>
      <motion.section className="story-opening" id="story-opening" style={{y: heroY, scale: heroScale, opacity: heroOpacity}}>
        <div className="story-opening-copy">
          <h1><span>Una historia</span><span>tejida a mano</span></h1>
          <motion.div initial={{scaleX: 0}} animate={{scaleX: 1}} transition={{duration: 1.1, delay: .45}}/>
          <p className="story-opening-deck">De la memoria del maestro Augusto Ascencio a una nueva generación que continúa transformando el oficio.</p>
        </div>
        <figure>
          <motion.div className="story-opening-media" initial={{opacity: 0, scale: 1.04}} animate={{opacity: 1, scale: 1}} transition={{duration: 1.2, ease: [.22, 1, .36, 1]}} style={{position: 'absolute', inset: 0}}>
            <Image src="/media/source-15.webp" fill priority loading="eager" sizes="100vw" quality={90} alt="Archivo familiar que da inicio a la historia de Ascencio Perú"/>
          </motion.div>
          <figcaption>Huancayo · Junín · Perú</figcaption>
        </figure>
        <div className="story-scroll-cue" aria-hidden="true"><span>Descubrir</span><i/></div>
      </motion.section>

      <div className="story-narrative" id="story-narrative" ref={narrativeRef}>
        <div className="story-narrative-stage">
          <AnimatePresence mode="sync" initial={false}>
            <motion.section
              className={`story-chapter ${active % 2 ? 'is-reversed' : ''} ${active === 3 ? 'is-dark' : ''} ${active === 0 ? 'is-first-scene' : ''}`}
              key={chapter.marker}
              initial={{opacity: 0, y: prefersReducedMotion ? 0 : 44, filter: prefersReducedMotion ? 'none' : 'blur(8px)'}}
              animate={{opacity: 1, y: 0, filter: 'blur(0px)'}}
              exit={{opacity: 0, y: prefersReducedMotion ? 0 : -44, filter: prefersReducedMotion ? 'none' : 'blur(8px)'}}
              transition={{duration: prefersReducedMotion ? .01 : .72, ease: [.22, 1, .36, 1]}}
            >
              <StoryVisual
                chapter={chapter}
                motionStyle={active === 0 ? {opacity: firstCollageOpacity, y: firstCollageY} : undefined}
              />
              <motion.article
                initial={false}
                animate={active === 0 ? undefined : {opacity: 1, scale: 1, y: 0}}
                style={active === 0 ? {opacity: firstDialogueOpacity, y: firstDialogueY, scale: firstDialogueScale} : undefined}
                transition={{duration: prefersReducedMotion ? .01 : .72, ease: [.22, 1, .36, 1]}}
              >
                <TypedStoryText text={chapter.text} reducedMotion={Boolean(prefersReducedMotion)} reveal={active !== 0 || firstDialogueReady || Boolean(prefersReducedMotion)}/>
              </motion.article>
            </motion.section>
          </AnimatePresence>
          <AnimatePresence>
            {active === 0 && (
              <motion.div
                className="story-first-mascot"
                key="first-scene-mascot"
                initial={false}
                style={{opacity: firstMascotOpacity}}
                exit={{opacity: 0}}
                aria-label="Alpaca saludando y presentando la historia"
              >
                <motion.div
                  className="story-first-mascot-rise"
                  style={{y: prefersReducedMotion ? '10%' : firstMascotY}}
                >
                  <Image
                    src="/media/mascot-narrating.png"
                    width={1254}
                    height={1254}
                    sizes="(max-width: 900px) 190px, 330px"
                    alt=""
                  />
                </motion.div>
              </motion.div>
            )}
          </AnimatePresence>
          {active > 0 && (
            <motion.div
              className={`story-mascot ${isTravelling ? 'is-travelling' : 'is-narrating'}`}
              style={{x: guideX, y: guideY, rotate: guideRotate, opacity: guideOpacity}}
              aria-label={isTravelling ? 'Alpaca deslizándose hacia el siguiente capítulo' : 'Alpaca narrando la historia'}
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
          )}
          <div className="story-stage-progress" aria-hidden="true"><motion.i style={{scaleX: narrativeProgress}}/></div>
        </div>
      </div>

      <section className="story-closing" id="story-closing">
        <p>2007 — 2026</p>
        <h2>El hilo continúa.</h2>
        <span>Huancayo · Perú</span>
      </section>
    </main>
  );
}
