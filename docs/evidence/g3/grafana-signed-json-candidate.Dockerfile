FROM grafana/grafana:13.4.1@sha256:5733544633c2af3000acf7cb689848aaa9a87f8562d15e3f27b3f0f1341263a7
USER root
RUN apk upgrade --no-cache && find /usr/share/grafana/data/plugins-bundled -mindepth 1 -maxdepth 1 ! -name canvas -exec rm -rf '{}' +
COPY plugin/marcusolsson-json-datasource /var/lib/grafana/plugins/marcusolsson-json-datasource
USER 472