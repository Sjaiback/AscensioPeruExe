import type {Metadata} from 'next';
import {hasLocale, NextIntlClientProvider} from 'next-intl';
import {getTranslations, setRequestLocale} from 'next-intl/server';
import {Allura, Cinzel, Cormorant_Garamond, Italiana, Manrope} from 'next/font/google';
import {notFound} from 'next/navigation';
import {routing} from '@/i18n/routing';
import {CartProvider} from '@/components/commerce/cart-provider';
import {LegalModal} from '@/components/legal/legal-modal';
import {ConsentBanner} from '@/components/legal/consent-banner';
import {CommerceChatbot} from '@/components/commerce/commerce-chatbot';
import '../globals.css';

const display = Italiana({subsets: ['latin'], weight: '400', variable: '--font-display'});
const sans = Manrope({subsets: ['latin'], variable: '--font-sans'});
const script = Allura({subsets: ['latin'], weight: '400', variable: '--font-script'});
const ceremonial = Cinzel({subsets: ['latin'], weight: ['500', '600'], variable: '--font-ceremonial'});
const warmSerif = Cormorant_Garamond({subsets: ['latin'], weight: ['500', '600'], style: ['normal', 'italic'], variable: '--font-warm-serif'});

type Props = {
  children: React.ReactNode;
  params: Promise<{locale: string}>;
};

export function generateStaticParams() {
  return routing.locales.map((locale) => ({locale}));
}

export async function generateMetadata({params}: Omit<Props, 'children'>): Promise<Metadata> {
  const {locale} = await params;
  if (!hasLocale(routing.locales, locale)) notFound();
  const t = await getTranslations({locale, namespace: 'Metadata'});
  const base = process.env.NEXT_PUBLIC_SITE_URL ?? 'http://127.0.0.1:3000';

  return {
    metadataBase: new URL(base),
    title: t('title'),
    description: t('description'),
    icons: {icon: '/brand/favicon.png'},
    alternates: {
      canonical: `/${locale}`,
      languages: Object.fromEntries(routing.locales.map((item) => [item, `/${item}`]))
    },
    openGraph: {
      title: t('title'),
      description: t('description'),
      images: ['/media/source-03.webp'],
      locale
    }
  };
}

export default async function LocaleLayout({children, params}: Props) {
  const {locale} = await params;
  if (!hasLocale(routing.locales, locale)) notFound();
  setRequestLocale(locale);

  return (
    <html lang={locale} className={`${display.variable} ${sans.variable} ${script.variable} ${ceremonial.variable} ${warmSerif.variable}`} data-scroll-behavior="smooth">
      <body>
        <NextIntlClientProvider><CartProvider>{children}<ConsentBanner/><LegalModal/><CommerceChatbot/></CartProvider></NextIntlClientProvider>
      </body>
    </html>
  );
}
