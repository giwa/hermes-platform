import * as pulumi from "@pulumi/pulumi";
import { z } from "zod";

const ConfigSchema = z.object({
  adapterMode: z.enum(["providerApi", "sshBootstrap"]).default("providerApi"),
  profile: z.string().min(1).default("cto"),
  repoUrl: z
    .string()
    .url()
    .default("https://github.com/example/hermes-platform.git"),
  branch: z.string().min(1).default("main"),
  publicSshKeys: z.array(z.string().min(1)).default([]),
  portainerAgentPort: z.number().int().positive().default(9001),
  allowedTcpPorts: z
    .array(z.number().int().positive())
    .default([22, 9001, 9443]),
  sshHost: z.string().min(1).optional(),
  sshUser: z.string().min(1).default("root"),
  sshPrivateKeyPath: z.string().min(1).optional(),
});

export type HermesInfraConfig = z.infer<typeof ConfigSchema>;

export function loadConfig(config = new pulumi.Config()): HermesInfraConfig {
  return ConfigSchema.parse({
    adapterMode: config.get("adapterMode") ?? "providerApi",
    profile: config.get("profile") ?? "cto",
    repoUrl:
      config.get("repoUrl") ?? "https://github.com/example/hermes-platform.git",
    branch: config.get("branch") ?? "main",
    publicSshKeys: config.getObject<string[]>("publicSshKeys") ?? [],
    portainerAgentPort: config.getNumber("portainerAgentPort") ?? 9001,
    allowedTcpPorts: config.getObject<number[]>("allowedTcpPorts") ?? [
      22, 9001, 9443,
    ],
    sshHost: config.get("sshHost"),
    sshUser: config.get("sshUser") ?? "root",
    sshPrivateKeyPath: config.get("sshPrivateKeyPath"),
  });
}
