FROM postgres:17.12-alpine3.25@sha256:84962f84a57fd2e6333de040999ad81cb6497e10bbf428579955fec06c5db325
# The upstream scripts invoke gosu to drop to the postgres user.
# Alpine's su-exec has the same interface for those invocations.
RUN apk add --no-cache busybox=1.38.0-r13 busybox-binsh=1.38.0-r13 ssl_client=1.38.0-r13 su-exec=0.3-r0 \
 && sed -i 's/exec gosu postgres/exec su-exec postgres/' /usr/local/bin/docker-entrypoint.sh /usr/local/bin/docker-ensure-initdb.sh \
 && rm /usr/local/bin/gosu
