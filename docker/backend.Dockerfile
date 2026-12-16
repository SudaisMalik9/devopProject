# ==============================================================================
# Stage 1: Dependency Builder
# ==============================================================================
FROM node:22-alpine AS builder

WORKDIR /app

COPY src/backend/package.json src/backend/package-lock.json* ./
RUN if [ -f package-lock.json ]; then npm ci --omit=dev; else npm install --omit=dev; fi

# ==============================================================================
# Stage 2: Hardened Non-Root Production Runtime
# ==============================================================================
FROM node:22-alpine AS production

ARG APP_VERSION=v1.0.0
ARG GIT_COMMIT_SHA=local

ENV NODE_ENV=production \
    PORT=5000 \
    APP_VERSION=${APP_VERSION} \
    GIT_COMMIT_SHA=${GIT_COMMIT_SHA}

WORKDIR /app

# Create dedicated non-root system user and group
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

COPY --from=builder --chown=appuser:appgroup /app/node_modules ./node_modules
COPY --chown=appuser:appgroup src/backend/package.json ./package.json
COPY --chown=appuser:appgroup src/backend/src ./src

USER appuser

EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://127.0.0.1:5000/health || exit 1

CMD ["node", "src/server.js"]
