import * as command from "@pulumi/command";
import * as pulumi from "@pulumi/pulumi";
import { readFileSync } from "node:fs";
import { renderCloudInit } from "../cloud-init";
import type { HermesInfraConfig } from "../config";
import type { AdapterResult } from "./types";

function requireSshValue(name: string, value: string | undefined): string {
  if (value && value.length > 0) {
    return value;
  }

  throw new Error(`adapterMode=sshBootstrap requires Pulumi config '${name}'.`);
}

function renderRemoteBootstrapCommand(config: HermesInfraConfig): string {
  const repoUrl = JSON.stringify(config.repoUrl);
  const branch = JSON.stringify(config.branch);
  const profile = JSON.stringify(config.profile);

  return `set -euo pipefail
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sh
fi
if ! id hermes >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash hermes
fi
usermod -aG docker hermes
install -d -o hermes -g hermes /opt/hermes-platform
if [ ! -d /opt/hermes-platform/.git ]; then
  git clone --branch ${branch} ${repoUrl} /opt/hermes-platform
else
  git -C /opt/hermes-platform fetch origin ${branch}
  git -C /opt/hermes-platform checkout ${branch}
  git -C /opt/hermes-platform pull --ff-only origin ${branch}
fi
chown -R hermes:hermes /opt/hermes-platform
printf "HERMES_PROFILE=%s\\nHERMES_STUB_MODE=true\\n" ${profile} > /opt/hermes-platform/.env
chown hermes:hermes /opt/hermes-platform/.env
docker compose -f /opt/hermes-platform/runtime/vps/portainer-agent-compose.yml up -d
`;
}

export function createSshBootstrapAdapter(
  config: HermesInfraConfig,
): AdapterResult {
  const host = requireSshValue("sshHost", config.sshHost);
  const privateKeyPath = requireSshValue(
    "sshPrivateKeyPath",
    config.sshPrivateKeyPath,
  );
  const bootstrap = new command.remote.Command("hermes-ssh-bootstrap", {
    connection: {
      host,
      user: config.sshUser,
      privateKey: readFileSync(privateKeyPath, "utf8"),
    },
    create: renderRemoteBootstrapCommand(config),
  });

  return {
    mode: "sshBootstrap",
    cloudInit: pulumi.output(renderCloudInit(config)),
    allowedTcpPorts: pulumi.output(config.allowedTcpPorts),
    portainerAgentPort: pulumi.output(config.portainerAgentPort),
    repoUrl: pulumi.output(config.repoUrl),
    branch: pulumi.output(config.branch),
    bootstrapId: bootstrap.id,
    operatorMessage: pulumi.output(`SSH bootstrap target selected: ${host}`),
  };
}
