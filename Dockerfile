# ETAPA 1: Descargar PocketBase
FROM alpine:3 AS downloader

ARG TARGETOS="linux"
ARG TARGETARCH="amd64"
ARG TARGETVARIANT=""
ARG VERSION="0.35.0"

ENV BUILDX_ARCH="${TARGETOS:-linux}_${TARGETARCH:-amd64}${TARGETVARIANT}"

RUN apk add --no-cache wget unzip

RUN wget https://github.com/pocketbase/pocketbase/releases/download/v${VERSION}/pocketbase_${VERSION}_${BUILDX_ARCH}.zip \
    && unzip pocketbase_${VERSION}_${BUILDX_ARCH}.zip \
    && chmod +x /pocketbase

# ETAPA 2: Instalar dependencias de Node.js/PocketPages
FROM node:20-alpine AS builder

WORKDIR /app

# ⚡ IMPORTANTE: Esta línea invalida el cache
ARG BUILD_DATE
RUN echo "Build date: ${BUILD_DATE}"

# Copiar package.json ANTES de npm install
COPY package*.json ./

# Limpiar cache de npm y reinstalar desde cero
RUN npm cache clean --force && npm install --production

# Verificar que el plugin se instaló
RUN ls -la node_modules/ | grep pocketpages

# Copiar el resto del proyecto DESPUÉS
COPY . .

# Si tienes un build script para CSS, ejecutarlo
RUN npm run dev:css 2>/dev/null || echo "No CSS build needed"

# ETAPA 3: Imagen final con PocketBase + Node.js runtime
FROM node:20-alpine

# Instalar dependencias del sistema
RUN apk update && apk add --no-cache ca-certificates su-exec && rm -rf /var/cache/apk/*

# Crear usuario no-root
RUN addgroup -S pbuser && adduser -S -G pbuser pbuser

# Copiar PocketBase desde downloader
COPY --from=downloader /pocketbase /usr/local/bin/pocketbase

# Crear directorios necesarios
RUN mkdir -p /pb_data /pb_hooks /app

# Copiar node_modules desde builder (con pocketpages instalado)
COPY --from=builder --chown=pbuser:pbuser /app/node_modules /app/node_modules

# Copiar archivos del proyecto
COPY --from=builder --chown=pbuser:pbuser /app/pb_hooks /pb_hooks
COPY --from=builder --chown=pbuser:pbuser /app/package*.json /app/

# Configurar NODE_PATH para que PocketBase encuentre los módulos
ENV NODE_PATH=/app/node_modules
ENV PATH="/app/node_modules/.bin:${PATH}"

# Crear entrypoint
RUN echo '#!/bin/sh' > /entrypoint.sh && \
    echo 'chown -R pbuser:pbuser /pb_data /pb_hooks /app' >> /entrypoint.sh && \
    echo 'chmod -R 755 /pb_data /pb_hooks /app' >> /entrypoint.sh && \
    echo 'cd /app' >> /entrypoint.sh && \
    echo 'exec su-exec pbuser /usr/local/bin/pocketbase serve --http=0.0.0.0:80 --dir=/pb_data --hooksDir=/pb_hooks' >> /entrypoint.sh && \
    chmod +x /entrypoint.sh

VOLUME ["/pb_data"]

EXPOSE 80

WORKDIR /app

ENTRYPOINT ["/entrypoint.sh"]
