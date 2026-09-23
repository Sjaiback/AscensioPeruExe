import type {NextConfig} from 'next';
import createNextIntlPlugin from 'next-intl/plugin';

const withNextIntl = createNextIntlPlugin('./src/i18n/request.ts');

const nextConfig: NextConfig = {
  poweredByHeader: false,
  reactStrictMode: true,
  output: 'standalone',
  turbopack: {
    root: process.cwd()
  },
  images: {
    formats: ['image/avif', 'image/webp'],
    qualities: [75, 90, 95]
  },
async rewrites() {
    const backend = process.env.BACKEND_INTERNAL_URL ?? process.env.NEXT_PUBLIC_BACKEND_URL ?? 'http://localhost:8080';
    return [
      {source: '/backend-api/:path*', destination: `${backend.replace(/\/$/, '')}/api/v1/:path*`},
      {source: '/backend-integrations/:path*', destination: `${backend.replace(/\/$/, '')}/:path*`},
      {source: '/backend-assets/:path*', destination: `${backend.replace(/\/$/, '')}/assets/:path*`},
      {source: '/backend-pages/:path*', destination: `${backend.replace(/\/$/, '')}/:path*`}
    ];
  }
};

export default withNextIntl(nextConfig);
