FROM mcr.microsoft.com/playwright:v1.62.1-noble@sha256:dcc5531e97840b9b5e794f2814476b21571c5124a3fca2267d73041f56e7580e AS dependencies
WORKDIR /probe
COPY apps/probe/package*.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund
FROM mcr.microsoft.com/playwright:v1.62.1-noble@sha256:dcc5531e97840b9b5e794f2814476b21571c5124a3fca2267d73041f56e7580e
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq && apt-get purge -y gstreamer1.0-plugins-bad libgstreamer-plugins-bad1.0-0 && apt-get autoremove -y && rm -rf /usr/lib/node_modules/npm /var/lib/apt/lists/*
WORKDIR /probe
COPY --from=dependencies /probe/node_modules ./node_modules
COPY apps/probe/package.json apps/probe/probe.mjs ./
USER pwuser
CMD ["node", "probe.mjs"]
