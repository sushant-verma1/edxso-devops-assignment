FROM golang:1.27.5-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS build
RUN apk add --no-cache git
RUN git init /src && git -C /src remote add origin https://github.com/grafana/grafana-prometheus-datasource.git && git -C /src fetch --depth 1 origin 6448787d9fd564f5b8c7b257185d68b5a16bb846 && git -C /src checkout --detach FETCH_HEAD && test "$(git -C /src rev-parse HEAD)" = 6448787d9fd564f5b8c7b257185d68b5a16bb846
WORKDIR /src
RUN GOWORK=off go get golang.org/x/net@v0.64.0 && GOWORK=off CGO_ENABLED=0 go build -mod=mod -tags=arrow_json_stdlib -o /out/plugin ./pkg
FROM grafana/grafana:13.4.1@sha256:5733544633c2af3000acf7cb689848aaa9a87f8562d15e3f27b3f0f1341263a7
USER root
RUN apk upgrade --no-cache && find /usr/share/grafana/data/plugins-bundled -mindepth 1 -maxdepth 1 ! -name prometheus -exec rm -rf '{}' +
COPY --from=build /out/plugin /usr/share/grafana/data/plugins-bundled/prometheus/gpx_grafana-prometheus-datasource_linux_amd64
USER 472
