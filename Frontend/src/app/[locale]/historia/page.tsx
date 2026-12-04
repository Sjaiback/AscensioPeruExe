import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';
import {StoryScrollExperience} from '@/components/story/story-scroll-experience';
import './story-gallery.css';

type Props = {params: Promise<{locale: string}>};

export default async function HistoryPage({params}: Props) {
  await prepareLocalizedPage(params);
  return <><SiteHeader/><StoryScrollExperience/><SiteFooter story/></>;
}
