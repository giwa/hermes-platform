import type { HermesInfraConfig } from "./config";

function renderSshKeys(keys: string[]): string {
  if (keys.length === 0) {
    return "";
  }

  const renderedKeys = keys
    .map((key) => `      - ${JSON.stringify(key)}`)
    .join("\n");
  return `
    ssh_authorized_keys:
${renderedKeys}`;
}

export function renderCloudInit(config: HermesInfraConfig): string {
  return `#cloud-config
package_update: true
package_upgrade: true
packages:
  - ca-certificates
  - curl
  - git
  - gnupg
  - unattended-upgrades

users:
  - name: hermes
    groups: [sudo]
    shell: /bin/bash
    sudo: ["ALL=(ALL) NOPASSWD:ALL"]${renderSshKeys(config.publicSshKeys)}

write_files:
  - path: /usr/local/bin/hermes-platform-bootstrap.sh
    permissions: "0755"
    owner: root:root
    content: |
      #!/usr/bin/env bash
      set -euo pipefail

      repo_url=${JSON.stringify(config.repoUrl)}
      branch=${JSON.stringify(config.branch)}
      profile=${JSON.stringify(config.profile)}

      install -d -o hermes -g hermes /opt/hermes-platform
      if [ ! -d /opt/hermes-platform/.git ]; then
        git clone --branch "$branch" "$repo_url" /opt/hermes-platform
      else
        git -C /opt/hermes-platform fetch origin "$branch"
        git -C /opt/hermes-platform checkout "$branch"
        git -C /opt/hermes-platform pull --ff-only origin "$branch"
      fi
      chown -R hermes:hermes /opt/hermes-platform
      printf "HERMES_PROFILE=%s\\nHERMES_STUB_MODE=true\\n" "$profile" > /opt/hermes-platform/.env
      chown hermes:hermes /opt/hermes-platform/.env

      docker compose -f /opt/hermes-platform/runtime/vps/portainer-agent-compose.yml up -d

runcmd:
  - curl -fsSL https://get.docker.com | sh
  - usermod -aG docker hermes
  - /usr/local/bin/hermes-platform-bootstrap.sh
`;
}
