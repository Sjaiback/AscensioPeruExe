import {ArrowRight} from 'lucide-react';
import {SiteHeader} from '@/components/navigation/site-header';
import {SiteFooter} from '@/components/layout/site-footer';
import {ShowroomPhoto} from '@/components/home/showroom-photo';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {Link} from '@/i18n/navigation';
import {showroomCopy, showroomCover, showroomPath} from '@/lib/showroom';
import './journal.css';

type Props = {params: Promise<{locale: string}>};

export default async function BlogPage({params}: Props) {
  const {locale} = await params;
  await prepareLocalizedPage(params);
  const copy = showroomCopy(locale);
  return <><SiteHeader/><main className="journal-page"><div>
    <h1>{copy.journal}</h1>
    <article className="journal-entry">
      <figure><ShowroomPhoto image={showroomCover} alt={copy.coverAlt} sizes="(max-width: 720px) 90vw, 460px"/></figure>
      <div><h2>{copy.title}</h2><p>{copy.summary}</p><Link href={showroomPath} className="journal-link">{copy.read}<ArrowRight size={17} aria-hidden="true"/></Link></div>
    </article>
  </div></main><SiteFooter/></>;
}
