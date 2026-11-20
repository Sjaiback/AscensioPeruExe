import {products as fallbackProducts, type Product} from './catalog';

const backendBase = (process.env.BACKEND_INTERNAL_URL ?? process.env.NEXT_PUBLIC_BACKEND_URL ?? 'http://localhost:8080').replace(/\/$/, '');

const countryByLocale: Record<string, string> = {es: 'PE', en: 'US', it: 'IT', fr: 'FR', pl: 'PL'};

function imagePath(path: string) {
  if (path.startsWith('/assets/')) return `/backend-assets${path.slice('/assets'.length)}`;
  return path;
}

function normalizeProduct(product: Product): Product {
  return {...product, image: imagePath(product.image), gallery: product.gallery.map(imagePath)};
}

export async function getProducts(locale = 'es'): Promise<Product[]> {
  try {
    const response = await fetch(`${backendBase}/api/v1/products`, {
      headers: {'X-Country-Code': countryByLocale[locale] ?? 'PE'},
      cache: 'no-store'
    });
    if (!response.ok) throw new Error(`backend products ${response.status}`);
    const payload = await response.json() as {products?: Product[]};
    if (!Array.isArray(payload.products)) throw new Error('invalid products response');
    return payload.products.filter(product => (product.stock ?? 0) > 0).map(normalizeProduct);
  } catch {
    return process.env.ALLOW_DEMO_CATALOG==='true'?fallbackProducts.filter(product => (product.stock ?? 0) > 0).map(normalizeProduct):[];
  }
}

export async function getProduct(slug: string, locale = 'es'): Promise<Product | undefined> {
  try {
    const response = await fetch(`${backendBase}/api/v1/products/${encodeURIComponent(slug)}`, {
      headers: {'X-Country-Code': countryByLocale[locale] ?? 'PE'},
      cache: 'no-store'
    });
    if (!response.ok) throw new Error(`backend product ${response.status}`);
    return normalizeProduct(await response.json() as Product);
  } catch {
    const fallback = process.env.ALLOW_DEMO_CATALOG==='true'?fallbackProducts.find(product => product.slug === slug):undefined;
    return fallback ? normalizeProduct(fallback) : undefined;
  }
}

export function backendBrowserURL(path: string) {
  return `/backend-api${path.startsWith('/') ? path : `/${path}`}`;
}
