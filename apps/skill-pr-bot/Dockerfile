# hadolint global ignore=DL3007,DL3008,DL4006,SC2174
FROM ubuntu:latest

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl git gnupg jq openssh-client \
    && mkdir -p /etc/apt/keyrings \
    && chmod 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      | tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /repo
COPY main.sh /usr/local/bin/skill-pr-bot
COPY pr_body_template.md /opt/hermes/pr_body_template.md
RUN chmod +x /usr/local/bin/skill-pr-bot

ENTRYPOINT ["/usr/local/bin/skill-pr-bot"]
