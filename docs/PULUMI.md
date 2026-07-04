# Pulumi

Hermes Platform uses Pulumi instead of Terraform. Infrastructure code lives in
`infra/pulumi` and uses TypeScript on the Node.js runtime.

## Tools

All execution goes through mise:

```bash
mise run setup
mise run test:pulumi
mise run pulumi:login-local
mise run pulumi:preview
mise run server:add
```

## Stack Config

Set stack configuration with Pulumi:

```bash
STACK=dev mise run pulumi:stack-init
pulumi -C infra/pulumi config set profile cto
pulumi -C infra/pulumi config set adapterMode providerApi
pulumi -C infra/pulumi config set repoUrl https://github.com/YOUR_ORG/hermes-platform.git
pulumi -C infra/pulumi config set branch main
pulumi -C infra/pulumi config set --path 'publicSshKeys[0]' 'ssh-ed25519 AAAA... user@example'
```

## Provider Policy

Hermes Platform supports exactly two VPS management adapter modes.

1. `providerApi`: use this when the target has a Provider API. Add the concrete
   Pulumi provider package in `infra/pulumi/package.json`, then implement that
   provider's resource creation inside `infra/pulumi/src/adapters/provider-api.ts`.
2. `sshBootstrap`: use this when the target has no Provider API but does expose
   SSH. Configure `sshHost`, `sshUser`, and `sshPrivateKeyPath`; Pulumi will use
   `@pulumi/command` to bootstrap Docker, clone the repo, and start the
   Portainer Agent.

The following target modes are out of scope for this plan: manual inventory
management, browser-only control panels, Terraform adapters, Pulumi dynamic
providers as the primary path, and VPS targets with neither Provider API nor
SSH.

Do not create `infra/terraform`.

## Server Lifecycle Commands

Provision or bootstrap a server:

```bash
STACK=prod mise run server:add
```

Destroy a server. This command requires explicit confirmation:

```bash
STACK=prod CONFIRM_DELETE=destroy mise run server:delete
```
