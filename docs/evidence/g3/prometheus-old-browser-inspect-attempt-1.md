# Legacy UI inspection attempt 1

The disposable Prometheus container was started with only `--enable-feature=old-ui`. That replaced the image's default command arguments, so Prometheus could not find its configuration file at `/prometheus/prometheus.yml` and the readiness check did not complete. The attempt was stopped and its disposable container removed. No legacy-UI result is claimed. The next attempt must supply the configuration and storage arguments explicitly.
