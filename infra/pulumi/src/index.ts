import { createProviderApiAdapter } from "./adapters/provider-api";
import { createSshBootstrapAdapter } from "./adapters/ssh-bootstrap";
import { assertSupportedAdapterMode } from "./adapters/types";
import { loadConfig } from "./config";
import * as pulumi from "@pulumi/pulumi";

const config = loadConfig();
const adapterMode = assertSupportedAdapterMode(config.adapterMode);
const adapter =
  adapterMode === "providerApi"
    ? createProviderApiAdapter(config)
    : createSshBootstrapAdapter(config);

export const adapterModeName = adapter.mode;
export const hermesProfile = config.profile;
export const allowedTcpPorts = adapter.allowedTcpPorts;
export const portainerAgentPort = adapter.portainerAgentPort;
export const repoUrl = adapter.repoUrl;
export const branch = adapter.branch;
export const cloudInit = adapter.cloudInit;
export const sshBootstrapId = adapter.bootstrapId ?? pulumi.output("");
export const operatorMessage = adapter.operatorMessage;
