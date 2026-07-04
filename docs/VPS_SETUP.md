# VPS Setup

## Management VPS

1. Install Docker and Docker Compose v2.
2. Deploy Portainer CE with `runtime/stacks/portainer-stack.yml`.
3. Open Portainer on port `9443`.
4. Store repository secrets in `.env` on the server; do not commit `.env`.

## Pulumi Preview

Before provisioning a host, inspect the bootstrap output:

```bash
mise run pulumi:preview
```

## Hermes VPS

1. Install Docker and Docker Compose v2.
2. Clone the repository.
3. Copy `.env.example` to `.env` and fill runtime secrets.
4. Start the Portainer Agent:

   ```bash
   mise run portainer-agent-up
   ```

5. Register the agent from the management Portainer instance.
6. Deploy `runtime/stacks/hermes-stack.yml` as a Git-backed stack.

## Redeploy

Use Portainer Git stack redeploy or a Portainer webhook after merging reviewed
changes to the base branch.
