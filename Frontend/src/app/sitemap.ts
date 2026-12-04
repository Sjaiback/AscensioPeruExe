import type {MetadataRoute} from 'next';
import {routing} from '@/i18n/routing';
import {products} from '@/lib/catalog';

const staticPaths = [
  {path: '', priority: '1.0'},
  {path: '/catalogo', priority: '0.9'},
  {path: '/acerca-de-nosotros', priority: '0.6'},
  {path: '/historia', priority: '0.6'},
  {path: '/oficio', priority: '0.6'},
  {path: '/contacto', priority: '0.6'},
  {path: '/blog', priority: '0.6'},
  {path: '/blog/apertura-showroom', priority: '0.6'},
  {path: '/libro-reclamaciones', priority: '0.4'},
  {path: '/cotizacion-exportacion', priority: '0.5'},
  {path: '/terminos', priority: '0.2'},
  {path: '/politica-privacidad', priority: '0.2'},
  {path: '/politica-cookies', priority: '0.2'}
];

export default function sitemap(): MetadataRoute.Sitemap {
  const base = process.env.NEXT_PUBLIC_SITE_URL ?? 'http://127.0.0.1:3000';
  const entries: MetadataRoute.Sitemap = [];

  for (const locale of routing.locales) {
    for (const page of staticPaths) {
      entries.push({
        url: `${base}/${locale}${page.path}`,
        lastModified: new Date('2026-09-18'),
        changeFrequency: 'weekly',
        priority: Number(page.priority)
      });
    }
    const slugs = products.filter(product => product.public).map(product => product.slug);
    for (const slug of slugs) {
      entries.push({
        url: `${base}/${locale}/catalogo/${slug}`,
        lastModified: new Date('2026-09-18'),
        changeFrequency: 'weekly',
        priority: 0.8
      });
    }
  }

  return entries;
}
