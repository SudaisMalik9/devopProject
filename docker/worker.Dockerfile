# ==============================================================================
# Stage 1: Dependency Builder
# ==============================================================================
FROM node:22-alpine AS builder

WORKDIR /app

COPY src/worker/package.json src/worker/package-lock.json* ./
RUN if [ -f package-lock.json ]; then npm ci --omit=dev; else npm install --omit=dev; fi

# ==============================================================================
# Stage 2: Hardened Non-Root Production Runtime
# ==============================================================================
FROM node:22-alpine AS production

ARG APP_VERSION=v1.0.0

ENV NODE_ENV=production \
    WORKER_PORT=5001 \
    APP_VERSION=${APP_VERSION}

WORKDIR /app

RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

COPY --from=builder --chown=appuser:appgroup /app/node_modules ./node_modules
COPY --chown=appuser:appgroup src/worker/package.json ./package.json
COPY --chown=appuser:appgroup src/worker/src ./src

USER appuser

EXPOSE 5001

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://127.0.0.1:5001/health || exit 1

CMD ["node", "src/index.js"]
