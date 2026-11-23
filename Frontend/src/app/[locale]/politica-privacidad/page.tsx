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
  return {title: legalCopy[locale]?.privacy.title};
}

export default async function PrivacidadPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(Promise.resolve({locale}));
  const copy = legalCopy[locale] ?? legalCopy.es!;
  return (
    <>
      <SiteHeader/>
      <main className="interior-page">
        <LegalDocument
          eyebrow={copy.privacy.eyebrow}
          title={copy.privacy.title}
          intro={copy.privacy.intro}
          image="/media/source-03.webp"
          sections={legalSections.privacy}
        />
      </main>
      <SiteFooter/>
    </>
  );
}