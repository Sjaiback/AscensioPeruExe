import Image from 'next/image';

type Props = {
  eyebrow: string;
  title: string;
  intro: string;
  image: string;
  imageAlt?: string;
};

export function InteriorHero({eyebrow, title, intro, image, imageAlt = ''}: Props) {
  return (
    <section className="interior-hero">
      <Image className="interior-hero-image" src={image} fill priority sizes="100vw" alt={imageAlt}/>
      <div className="interior-hero-shade"/>
      <div className="interior-hero-copy">
        <p className="eyebrow">{eyebrow}</p>
        <h1>{title}</h1>
        <p>{intro}</p>
      </div>
    </section>
  );
}
