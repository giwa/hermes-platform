# hadolint global ignore=DL3007,DL3008
FROM ubuntu:latest

ARG HERMES_INSTALL_COMMAND=""

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl git jq tini \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /usr/bin/bash hermes \
    && mkdir -p /opt/hermes/skills/core /opt/hermes/skills/team /var/hermes/skills/learned /var/hermes/data \
    && chown -R hermes:hermes /home/hermes /var/hermes

RUN if [ -n "$HERMES_INSTALL_COMMAND" ]; then bash -lc "$HERMES_INSTALL_COMMAND"; fi

COPY entrypoint.sh /usr/local/bin/hermes-entrypoint.sh
COPY healthcheck.sh /usr/local/bin/hermes-healthcheck.sh
RUN chmod +x /usr/local/bin/hermes-entrypoint.sh /usr/local/bin/hermes-healthcheck.sh

ENV HERMES_HOME=/home/hermes/.hermes
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/hermes-entrypoint.sh"]
HEALTHCHECK --interval=30s --timeout=5s --retries=3 CMD ["/usr/local/bin/hermes-healthcheck.sh"]
