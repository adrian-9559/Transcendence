# Proxy HTTPS: la ÚNICA puerta de entrada desde el navegador.
# Termina TLS y reparte: sockets del backend (/api/chat, /api/race) al
# backend y todo lo demás al frontend. Así hay un solo origen y un solo
# certificado que aceptar.
FROM nginx:stable-alpine

# Certificado autofirmado para localhost. Se crea al construir la imagen
# (la caché de Docker lo conserva entre `make`, así el navegador no pide
# aceptarlo de nuevo en cada arranque). Solo para local: en producción
# (Vercel/Render) el HTTPS lo pone la plataforma.
RUN apk add --no-cache openssl \
 && mkdir -p /etc/nginx/certs \
 && openssl req -x509 -nodes -newkey rsa:2048 -days 825 \
      -keyout /etc/nginx/certs/localhost.key \
      -out /etc/nginx/certs/localhost.crt \
      -subj "/CN=localhost" \
      -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" \
 && chmod 600 /etc/nginx/certs/localhost.key

COPY nginx.conf /etc/nginx/conf.d/default.conf
