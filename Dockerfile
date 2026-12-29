FROM node:24.24.0-alpine3.25@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f AS build
WORKDIR /srv/app
COPY package*.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund
COPY apps ./apps
COPY packages/db ./packages/db
ARG VITE_GENERATE_API_BASE=/api
RUN npm run build
RUN npm prune --omit=dev --ignore-scripts --no-audit --no-fund

FROM node:24.24.0-alpine3.25@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f
RUN apk add --no-cache busybox=1.38.0-r13 busybox-binsh=1.38.0-r13 ssl_client=1.38.0-r13 \
 && rm -rf /usr/local/lib/node_modules /opt/yarn* /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/yarn /usr/local/bin/yarnpkg
WORKDIR /srv/app
COPY --from=build /srv/app/package.json ./package.json
COPY --from=build /srv/app/node_modules ./node_modules
COPY --from=build /srv/app/apps/api ./apps/api
COPY --from=build /srv/app/apps/worker ./apps/worker
COPY --from=build /srv/app/packages/db ./packages/db
COPY --from=build /srv/app/dist ./dist
USER node
ENTRYPOINT ["node"]
CMD ["apps/api/server.mjs"]
