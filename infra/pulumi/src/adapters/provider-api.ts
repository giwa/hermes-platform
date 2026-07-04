import * as pulumi from "@pulumi/pulumi";
import { renderCloudInit } from "../cloud-init";
import type { HermesInfraConfig } from "../config";
import type { AdapterResult } from "./types";

export function createProviderApiAdapter(
  config: HermesInfraConfig,
): AdapterResult {
  const cloudInit = renderCloudInit(config);

  return {
    mode: "providerApi",
    cloudInit: pulumi.output(cloudInit),
    allowedTcpPorts: pulumi.output(config.allowedTcpPorts),
    portainerAgentPort: pulumi.output(config.portainerAgentPort),
    repoUrl: pulumi.output(config.repoUrl),
    branch: pulumi.output(config.branch),
    operatorMessage: pulumi.output(
      "Provider API target selected. Provider resources must live in infra/pulumi/src/adapters/provider-api.ts and pass cloudInit as instance user data.",
    ),
  };
}
