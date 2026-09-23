import createMiddleware from 'next-intl/middleware';
import {NextRequest, NextResponse} from 'next/server';
import {routing, type AppLocale} from './i18n/routing';

const intlMiddleware = createMiddleware(routing);
const localePattern = new RegExp(`^/(${routing.locales.join('|')})(/|$)`);

const spanishCountries = new Set([
  'PE', 'MX', 'AR', 'BO', 'CL', 'CO', 'CR', 'CU', 'DO', 'EC', 'GT', 'HN',
  'NI', 'PA', 'PY', 'PR', 'SV', 'UY', 'VE', 'ES'
]);

function localeFromCountry(country: string | null): AppLocale {
  const code = country?.toUpperCase();
  if (code === 'PL') return 'pl';
  if (code === 'IT') return 'it';
  if (code === 'FR') return 'fr';
  if (code && spanishCountries.has(code)) return 'es';
  return 'en';
}

function detectLocale(request: NextRequest): AppLocale {
  const saved = request.cookies.get('NEXT_LOCALE')?.value;
  if (routing.locales.includes(saved as AppLocale)) return saved as AppLocale;

  const country = request.headers.get('x-vercel-ip-country')
    ?? request.headers.get('cf-ipcountry')
    ?? request.headers.get('x-country-code');

  return localeFromCountry(country);
}

export default function proxy(request: NextRequest) {
  if (request.nextUrl.pathname.startsWith('/backend-api/') || request.nextUrl.pathname.startsWith('/backend-integrations/') || request.nextUrl.pathname.startsWith('/backend-assets/') || request.nextUrl.pathname.startsWith('/backend-pages/')) {
    return NextResponse.next();
  }
  if (localePattern.test(request.nextUrl.pathname)) return intlMiddleware(request);

  const locale = detectLocale(request);
  const url = request.nextUrl.clone();
  url.pathname = `/${locale}${url.pathname === '/' ? '' : url.pathname}`;
  return NextResponse.redirect(url);
}

export const config = {
  matcher: ['/((?!api|backend-api|backend-integrations|backend-assets|backend-pages|_next|_vercel|.*\\..*).*)']
};
