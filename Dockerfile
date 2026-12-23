# Image de production (CI : homelab-templates ci-node). Étapes : deps → test → build → runtime.
# Les réglages propres à chaque instance (adresse, base, S3…) sont donnés au démarrage, pas à la construction.
FROM node:26.15.0-trixie-slim@sha256:d1bc497dd8ceb2b022365a924f667bca16d1cfe64079911ede70f426a8346818 AS base
WORKDIR /app
RUN chown node:node /app
USER node

FROM base AS deps
# Adresse factice : « prisma generate » lit la configuration mais ne se connecte pas (absente de l'image finale).
ENV BUILD_DATABASE_URL=postgresql://build:build@localhost:5432/build
COPY --chown=node:node package.json package-lock.json .npmrc ./
RUN npm ci --no-audit --no-fund

FROM deps AS test
COPY --chown=node:node . .
RUN DATABASE_URL="$BUILD_DATABASE_URL" npx prisma generate && npx vitest run --passWithNoTests

FROM deps AS build
COPY --chown=node:node . .
ENV NEXT_TELEMETRY_DISABLED=1
RUN DATABASE_URL="$BUILD_DATABASE_URL" npx prisma generate && npm run build

# Dépendances de production seulement (pas de vitest, vite… dans l'image finale) ; la CLI Prisma
# est une dépendance de production : elle sert aux migrations lancées par le déploiement.
FROM base AS prod-deps
ENV BUILD_DATABASE_URL=postgresql://build:build@localhost:5432/build
COPY --chown=node:node package.json package-lock.json .npmrc ./
COPY --chown=node:node prisma ./prisma
COPY --chown=node:node prisma.config.ts ./
RUN npm ci --omit=dev --no-audit --no-fund && DATABASE_URL="$BUILD_DATABASE_URL" npx prisma generate

FROM node:26.15.0-trixie-slim@sha256:d1bc497dd8ceb2b022365a924f667bca16d1cfe64079911ede70f426a8346818 AS runtime
# ffmpeg et python3 : nécessaires à yt-dlp. yt-dlp : version figée, somme vérifiée
# (à mettre à jour par PR quand YouTube casse les téléchargements).
ARG YTDLP_VERSION=2026.12.12
ARG YTDLP_SHA256=64dc23fcd1838b1c085d20b4e60c63add7d8847f93348f58f28dc91ddf9a07cf
RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg python3 ca-certificates curl \
 && curl -fsSL -o /usr/local/bin/yt-dlp "https://github.com/yt-dlp/yt-dlp/releases/download/${YTDLP_VERSION}/yt-dlp" \
 && echo "${YTDLP_SHA256}  /usr/local/bin/yt-dlp" | sha256sum -c - \
 && chmod 0755 /usr/local/bin/yt-dlp \
 && apt-get purge -y curl && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
# Système de fichiers en lecture seule en production : caches et fichiers temporaires dans /tmp.
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 HOME=/tmp XDG_CACHE_HOME=/tmp/.cache PORT=3000 HOSTNAME=0.0.0.0
WORKDIR /app
COPY --from=prod-deps --chown=root:root /app/node_modules ./node_modules
COPY --from=build --chown=root:root /app/.next ./.next
COPY --from=build --chown=root:root /app/public ./public
COPY --chown=root:root package.json next.config.ts prisma.config.ts ./
COPY --chown=root:root prisma ./prisma
USER node
EXPOSE 3000
CMD ["node_modules/.bin/next", "start"]
