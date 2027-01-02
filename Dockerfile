# syntax=docker/dockerfile:1
# Stage 1: Build frontend and transpile backend TypeScript on native host platform (Fast, no QEMU emulation slowdown)
FROM --platform=$BUILDPLATFORM mirror.gcr.io/library/node:26-alpine AS builder
WORKDIR /app
COPY package*.json package-lock.json* ./
RUN --mount=type=cache,target=/root/.npm,sharing=locked npm ci
COPY . .
RUN npm run build
RUN npm run build:backend
# Strip dev files (.map, .d.ts, .ts) not needed in production runtime
RUN find dist/server -type f \( -name "*.map" -o -name "*.d.ts" \) -delete && \
    find addon -type f -name "*.ts" -delete

# Stage 2: Runtime image for target platform
FROM mirror.gcr.io/library/alpine:3.25 AS runner
WORKDIR /app
LABEL org.opencontainers.image.licenses="AGPL-3.0-or-later AND FSL-1.1-ALv2"
RUN apk upgrade --no-cache && apk add --no-cache ca-certificates nodejs
COPY package*.json package-lock.json* ./
# Install production dependencies with temporary npm in a single layer so npm leaves zero footprint,
# prune doc/test/type files, and strip unused better-sqlite3 source and cross-platform prebuilds
RUN --mount=type=cache,target=/root/.npm,sharing=locked apk add --no-cache npm && \
    npm ci --omit=dev --no-audit --no-fund && \
    apk del --no-cache npm && \
    rm -rf node_modules/better-sqlite3/deps node_modules/better-sqlite3/src && \
    ARCH="$(case "$(uname -m)" in x86_64) echo x64;; aarch64) echo arm64;; esac)" && \
    if [ -n "$ARCH" ] && [ -f "node_modules/better-sqlite3/prebuilds/linuxmusl-${ARCH}.node" ]; then \
      find node_modules/better-sqlite3/prebuilds -type f ! -name "linuxmusl-${ARCH}.node" -delete; \
    fi && \
    find node_modules -type f \( -name "*.md" -o -name "*.map" -o -name "*.d.ts" -o -name "*.ts" -o -name "LICENSE*" -o -name "CHANGELOG*" \) -delete && \
    find node_modules -type d \( -name "test" -o -name "tests" -o -name "__tests__" -o -name "example" -o -name "examples" -o -name "docs" \) -exec rm -rf {} + 2>/dev/null || true
COPY --from=builder /app/addon ./addon
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/public ./public
COPY --from=builder /app/LICENSE /app/LICENSE-FSL.md /app/LICENSING.md /app/NOTICE /app/TRADEMARKS.md /app/THIRD_PARTY_NOTICES.txt ./
COPY --from=builder /app/LICENSES ./LICENSES
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && \
    chmod +x /usr/local/bin/entrypoint.sh

ENV UV_THREADPOOL_SIZE=16
ENV DOTENV_CONFIG_QUIET=true

ARG PORT=3232
EXPOSE ${PORT}

HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD ["node", "-e", "fetch('http://127.0.0.1:' + (process.env.PORT || 3232) + '/health/live').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"]

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

