import { describe, expect, it } from "vitest";
import { renderCloudInit } from "../src/cloud-init";
import type { HermesInfraConfig } from "../src/config";

function baseConfig(
  overrides: Partial<HermesInfraConfig> = {},
): HermesInfraConfig {
  return {
    adapterMode: "providerApi",
    profile: "cto",
    repoUrl: "https://github.com/example/hermes-platform.git",
    branch: "main",
    publicSshKeys: [],
    portainerAgentPort: 9001,
    allowedTcpPorts: [22, 9001, 9443],
    sshUser: "root",
    ...overrides,
  };
}

describe("renderCloudInit", () => {
  it("installs Docker and starts the Portainer Agent stack", () => {
    const rendered = renderCloudInit(baseConfig());

    expect(rendered).toContain("https://get.docker.com");
    expect(rendered).toContain("runtime/vps/portainer-agent-compose.yml up -d");
  });

  it("renders SSH public keys when provided", () => {
    const rendered = renderCloudInit(
      baseConfig({ publicSshKeys: ["ssh-ed25519 example hermes@example"] }),
    );

    expect(rendered).toContain("ssh_authorized_keys");
    expect(rendered).toContain("ssh-ed25519 example hermes@example");
  });
});
