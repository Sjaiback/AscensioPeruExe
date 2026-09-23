import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteHeader} from '@/components/navigation/site-header';
import {StoryScrollExperience} from '@/components/story/story-scroll-experience';

type Props = {params: Promise<{locale: string}>};

export default async function HistoryPage({params}: Props) {
  await prepareLocalizedPage(params);
  return <><SiteHeader/><StoryScrollExperience/></>;
}
