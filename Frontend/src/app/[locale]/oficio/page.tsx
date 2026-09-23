import Image from 'next/image';
import {getTranslations} from 'next-intl/server';
import {InteriorHero} from '@/components/layout/interior-hero';
import {prepareLocalizedPage} from '@/components/layout/localized-page';
import {SiteFooter} from '@/components/layout/site-footer';
import {SiteHeader} from '@/components/navigation/site-header';

type Props = {params: Promise<{locale: string}>};

export default async function CraftPage({params}: Props) {
  await prepareLocalizedPage(params);
  const t = await getTranslations('Pages');
  const steps = [['01','craftFiber','craftFiberBody'],['02','craftLoom','craftLoomBody'],['03','craftFinish','craftFinishBody']] as const;
  return <><SiteHeader/><main className="interior-page"><InteriorHero eyebrow={t('craftEyebrow')} title={t('craftTitle')} intro={t('craftIntro')} image="/media/source-02.webp"/><section className="craft-route"><figure><Image src="/media/source-03.webp" fill sizes="(max-width: 720px) 100vw, 44vw" alt=""/></figure><div className="craft-route-list">{steps.map(([number,title,body])=><article key={number}><span>{number}</span><div><h2>{t(title)}</h2><p>{t(body)}</p></div></article>)}</div></section></main><SiteFooter/></>;
}
