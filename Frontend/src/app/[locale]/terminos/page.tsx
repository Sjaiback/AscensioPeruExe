import type {Metadata} from 'next';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {LegalDocument} from '@/components/legal/legal-document';
import {legalSections} from '@/components/legal/legal-sections';
import {legalCopy} from '@/components/legal/legal-copy';

type Props = {params: Promise<{locale: string}>};

export async function generateMetadata({params}: Props): Promise<Metadata> {
  const {locale} = await params;
  return {title: legalCopy[locale]?.terms.title};
}

export default async function TerminosPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(Promise.resolve({locale}));
  const copy = legalCopy[locale] ?? legalCopy.es!;
  return (
    <>
      <SiteHeader/>
      <main className="interior-page">
        <LegalDocument
          eyebrow={copy.terms.eyebrow}
          title={copy.terms.title}
          intro={copy.terms.intro}
          image="/media/source-12.webp"
          sections={legalSections.terms}
        />
      </main>
      <SiteFooter/>
    </>
  );
}