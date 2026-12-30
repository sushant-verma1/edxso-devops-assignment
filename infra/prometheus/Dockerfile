FROM golang:1.27.5-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS source
RUN apk add --no-cache git
RUN git clone --depth 1 --branch v3.17.0 https://github.com/prometheus/prometheus.git /src && test "$(git -C /src rev-parse HEAD)" = 09044a3c117f4690a75518ae0ef591a9c7181939
FROM node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202 AS ui
RUN npm install -g pnpm@11.11.0
COPY --from=source /src/web/ui /ui
RUN mv /ui/react-app/config-overrides.js /ui/react-app/config-overrides.upstream.js
COPY infra/prometheus/ui-patch/ /ui/
WORKDIR /ui
RUN node retire-age-exception.mjs && pnpm install --frozen-lockfile && pnpm --dir react-app install --frozen-lockfile && \
    node verify-minifier-removed.mjs && pnpm audit --audit-level high && pnpm --dir react-app audit --audit-level high && bash build_ui.sh --all
FROM source AS build
WORKDIR /src
COPY --from=ui /ui/static /src/web/ui/static
RUN apk add --no-cache bash gzip && bash scripts/compress_assets.sh
RUN GOWORK=off go get golang.org/x/net@v0.64.0 && \
    GOWORK=off CGO_ENABLED=0 go build -tags=netgo,builtinassets -mod=mod -ldflags='-X github.com/prometheus/common/version.Version=3.17.0 -X github.com/prometheus/common/version.Revision=09044a3c117f4690a75518ae0ef591a9c7181939-security-rebuild' -o /out/prometheus ./cmd/prometheus && \
    GOWORK=off CGO_ENABLED=0 go build -tags=netgo,builtinassets -mod=mod -ldflags='-X github.com/prometheus/common/version.Version=3.17.0 -X github.com/prometheus/common/version.Revision=09044a3c117f4690a75518ae0ef591a9c7181939-security-rebuild' -o /out/promtool ./cmd/promtool
FROM prom/prometheus:v3.17.0@sha256:a6f2ddb4d32d78318cb4b13444db5bc15121785be19b74599ae1067a9a20761c
COPY --from=build /out/prometheus /bin/prometheus
COPY --from=build /out/promtool /bin/promtool
