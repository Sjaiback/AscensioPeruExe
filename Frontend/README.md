# Ascencio Perú — Frontend Fase 3

Landing internacional construida con Next.js 16 App Router, TypeScript, Tailwind CSS 4, Motion y next-intl.

## Ejecutar

```powershell
npm install
npm run dev
```

El frontend consume el backend Go de `D:\PruebaApis\ascencio\backend` en
`http://localhost:8080`. Inicia ambos servicios para tener catálogo,
sesiones, cuenta y carrito conectados:

```powershell
# terminal 1 (backend Go)
cd D:\PruebaApis\ascencio\backend
.\cmd\api\bin\api.exe

# terminal 2 (frontend Next/React)
cd D:\TallerTextilAscensio\frontend
npm run dev
```

Producción:

```powershell
npm run build
npm start
```

## Rutas

- `/es`: Perú, México, España y Latinoamérica hispanohablante.
- `/en`: EE. UU., Canadá y fallback global.
- `/it`: Italia.
- `/fr`: Francia.
- `/pl`: Polonia.

`src/proxy.ts` resuelve primero la preferencia manual guardada y después las cabeceras `x-vercel-ip-country`, `cf-ipcountry` o `x-country-code`. Cualquier país sin correspondencia usa inglés.

## Estructura

```text
src/
├─ app/[locale]/       layout y landing localizados
├─ components/
│  ├─ navigation/      header, menú móvil, selector de idioma
│  └─ story/           hero, hebra generacional, colección
├─ i18n/               routing, navegación y carga de mensajes
├─ lib/                utilidades compartidas
└─ proxy.ts            geolocalización y prefijo de idioma
messages/              es, en, it, fr y pl
public/brand/          logo registrado sin alteración cromática
public/media/          fotografías existentes optimizadas en WebP
```

## Integraciones conectadas

- Catálogo, cuenta y carrito sincronizados con la sesión firmada del backend Go.
- Checkout `/es/checkout` con validación DNI/RUC, búsqueda de dirección Nominatim,
  mapa OpenStreetMap y coordinación de pago manual (sin pasarela todavía).
- Inicio de sesión con Google; GitHub y Facebook aparecen al configurar sus
  credenciales en el `.env` del backend.
- Los pedidos muestran confirmación SMTP simulada en desarrollo; al activar
  `SMTP_ENABLED` pasan a envío real.
