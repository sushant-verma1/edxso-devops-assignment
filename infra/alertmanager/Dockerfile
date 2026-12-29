FROM golang:1.27.5-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS source
RUN apk add --no-cache git
RUN git clone --depth 1 --branch v0.35.1 https://github.com/prometheus/alertmanager.git /src && test "$(git -C /src rev-parse HEAD)" = cc2a702d3833dcdb115465827b2820cdef8a0a38
FROM source AS build
WORKDIR /src
COPY infra/alertmanager/ui-dist /src/ui/app/dist
RUN GOWORK=off go get golang.org/x/net@v0.64.0 && \
    GOWORK=off CGO_ENABLED=0 go build -mod=mod -ldflags='-X github.com/prometheus/common/version.Version=0.35.1 -X github.com/prometheus/common/version.Revision=cc2a702d3833dcdb115465827b2820cdef8a0a38-security-rebuild' -o /out/alertmanager ./cmd/alertmanager && \
    GOWORK=off CGO_ENABLED=0 go build -mod=mod -ldflags='-X github.com/prometheus/common/version.Version=0.35.1 -X github.com/prometheus/common/version.Revision=cc2a702d3833dcdb115465827b2820cdef8a0a38-security-rebuild' -o /out/amtool ./cmd/amtool
FROM prom/alertmanager:v0.35.1@sha256:4e3d029e69c7f61dd53a2b31a3dc427a2b81736cffca185c0854075e07969e36
COPY --from=build /out/alertmanager /bin/alertmanager
COPY --from=build /out/amtool /bin/amtool
