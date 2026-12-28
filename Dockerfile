FROM node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202
WORKDIR /srv/app
COPY package*.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund
COPY apps ./apps
COPY packages/db ./packages/db
RUN npm run build
USER node
CMD ["node", "apps/api/server.mjs"]
