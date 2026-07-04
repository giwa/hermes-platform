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

## Add, Recover, and Delete

Add a server through Pulumi:

```bash
STACK=prod mise run server:add
```

Recover a server from the latest restic backup:

```bash
BACKUP_ENV=prod \
RESTIC_REPOSITORY=gs:your-hermes-backup-bucket:/prod \
RESTIC_PASSWORD=change-me \
GOOGLE_PROJECT_ID=your-gcp-project-id \
GOOGLE_APPLICATION_CREDENTIALS=/etc/hermes-platform/gcs-restic-key.json \
mise run recover:vps
```

Delete a server through Pulumi:

```bash
STACK=prod CONFIRM_DELETE=destroy mise run server:delete
```

Use `DRY_RUN=true mise run recover:vps` to preview recovery commands before
touching Docker state.

## Redeploy

Use Portainer Git stack redeploy or a Portainer webhook after merging reviewed
changes to the base branch.
