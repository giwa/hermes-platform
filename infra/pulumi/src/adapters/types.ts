import type * as pulumi from "@pulumi/pulumi";

export const SUPPORTED_ADAPTER_MODES = ["providerApi", "sshBootstrap"] as const;

export type AdapterMode = (typeof SUPPORTED_ADAPTER_MODES)[number];

export type AdapterResult = {
  mode: AdapterMode;
  cloudInit: pulumi.Output<string>;
  allowedTcpPorts: pulumi.Output<number[]>;
  portainerAgentPort: pulumi.Output<number>;
  repoUrl: pulumi.Output<string>;
  branch: pulumi.Output<string>;
  bootstrapId?: pulumi.Output<string>;
  operatorMessage: pulumi.Output<string>;
};

export function assertSupportedAdapterMode(value: string): AdapterMode {
  if (SUPPORTED_ADAPTER_MODES.includes(value as AdapterMode)) {
    return value as AdapterMode;
  }

  throw new Error(
    `Unsupported Pulumi adapter mode: ${value}. Supported modes: ${SUPPORTED_ADAPTER_MODES.join(", ")}`,
  );
}
