FROM node:22-alpine

WORKDIR /app
RUN corepack enable

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY packages/astro-notes-theme/package.json packages/astro-notes-theme/package.json
RUN pnpm install --frozen-lockfile

COPY . .
RUN mkdir -p content/notes content/site content/examples

ENV HOST=0.0.0.0
ENV PORT=4321
ENV CONTENT_SOURCE=/content
EXPOSE 4321

HEALTHCHECK --interval=30s --timeout=3s --start-period=90s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:4321/').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

ENTRYPOINT ["node", "scripts/container-entrypoint.mjs"]
