import {hasLocale} from 'next-intl';
import {setRequestLocale} from 'next-intl/server';
import {notFound} from 'next/navigation';
import {SiteHeader} from '@/components/navigation/site-header';
import {RetailHome} from '@/components/home/retail-home';
import {RetailFooter} from '@/components/home/retail-footer';
import {routing} from '@/i18n/routing';

type Props = {params: Promise<{locale: string}>};

export default async function HomePage({params}: Props) {
  const {locale} = await params;
  if (!hasLocale(routing.locales, locale)) notFound();
  setRequestLocale(locale);
  return (
    <>
      <SiteHeader storefront/>
      <RetailHome locale={locale}/>
      <RetailFooter/>
    </>
  );
}
