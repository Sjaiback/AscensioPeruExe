# Acceso público del ERP SOA

El proxy Caddy de la VPS y los procesos SOA deben compartir la red Docker
`ascencio-web_default`. El dominio `erp.${SITE_DOMAIN}` apunta a `esb:5000`.
El antiguo destino `ascencio-erp-soa:15080` dejó de existir al separar los procesos.

La plantilla del proxy se conserva en `deploy/Caddyfile.vps`. Instalarla en el
archivo que monta el contenedor Caddy, conservando `SITE_DOMAIN` en su entorno.
Si se reemplaza ese archivo mediante un rename (por ejemplo `sed -i`), recrear
solo el contenedor proxy para renovar el bind mount; una recarga del archivo
antiguo todavía montado no aplica la nueva configuración.

Validar el login público por HTTPS y `/soa/health` después de cada despliegue.
El 20 de noviembre de 2026 se corrigió este destino y se comprobó el acceso
después de recrear el proxy. No se cambiaron las credenciales de acceso.
