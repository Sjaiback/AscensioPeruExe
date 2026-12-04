import {RetailFooter} from '@/components/home/retail-footer';

export function SiteFooter({story = false}: {story?: boolean} = {}) {
  return <RetailFooter story={story}/>;
}
