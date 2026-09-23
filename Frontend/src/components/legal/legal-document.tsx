import {InteriorHero} from '@/components/layout/interior-hero';

export type LegalSection =
  | {heading?: string; paragraphs?: string[]; list?: string[]}
  | {heading?: string; list: string[]}
  | {heading?: string; paragraphs: string[]};

type Props = {
  eyebrow: string;
  title: string;
  intro: string;
  image: string;
  sections: LegalSection[];
};

export function LegalDocument({eyebrow, title, intro, image, sections}: Props) {
  return (
    <>
      <InteriorHero eyebrow={eyebrow} title={title} intro={intro} image={image}/>
      <section className="legal-copy">
        {sections.map((section, index) => {
          const heading = 'heading' in section && section.heading ? <h2>{section.heading}</h2> : null;
          const paragraphs = 'paragraphs' in section && section.paragraphs && section.paragraphs.length > 0
            ? section.paragraphs.map((paragraph, paragraphIndex) => <p key={paragraphIndex} dangerouslySetInnerHTML={{__html: paragraph}}/>)
            : null;
          const list = 'list' in section && section.list ? <ul>{section.list.map((item, itemIndex) => <li key={itemIndex} dangerouslySetInnerHTML={{__html: item}}/>)}</ul> : null;
          return <div className="legal-block" key={index}>{heading}{paragraphs}{list}</div>;
        })}
      </section>
    </>
  );
}