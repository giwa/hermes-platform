# Hermes Platform Operator Manual

This manual is the operator-facing runbook for local validation, VPS onboarding,
Portainer administration, backups, recovery, monitoring, firewall rules, and
server removal.

## Operating Model

- Git is the source of truth for compose files, profiles, skills, Pulumi, and
  operational scripts.
- Portainer is the control plane for environments, logs, containers, volumes,
  and stacks.
- Pulumi manages VPS creation or SSH bootstrap.
- restic stores runtime backups outside the VPS.
- Docker volumes store runtime state.

## Local Startup

Start Portainer:

```bash
mise run portainer-up
```

Start the local Hermes runtime:

```bash
mise run local-up
```

Start the local Portainer Agent simulation:

```bash
mise run portainer-agent-up
```

Register the simulated server in Portainer:

```text
Environment type: Docker Standalone
Connection method: Agent
Name: local-simulated-vps
Environment URL: host.docker.internal:9001
```

Stop local services:

```bash
mise run local-down
mise run portainer-agent-down
mise run portainer-down
```

## Portainer Console

Use Portainer for prepared runtime actions:

- `Home`: view registered environments.
- `Environments`: register VPS agents.
- `Stacks`: deploy or redeploy compose stacks.
- `Containers`: inspect logs, restart containers, open console.
- `Volumes`: confirm runtime volume existence.
- `Images`: review pulled images.
- `Networks`: inspect Docker networking.

Do not rely on Portainer as the backup system. Restore data on the host with
the `mise` commands in this manual, then use Portainer to verify the result.

## Add A VPS

Use one of the supported infrastructure adapters:

- `providerApi`: Provider API exists. Implement and use a Pulumi provider
  adapter.
- `sshBootstrap`: Provider API does not exist, but SSH is available. Pulumi uses
  SSH bootstrap to install Docker, clone this repository, and start the
  Portainer Agent.

Provision or bootstrap the selected stack:

```bash
STACK=prod mise run server:add
```

After the server is ready:

1. Open Portainer on the management VPS.
2. Go to `Environments`.
3. Add a Docker Standalone Agent environment.
4. Set the endpoint to the VPS Agent address, usually `VPS_PRIVATE_IP:9001`.
5. Deploy `runtime/stacks/hermes-stack.yml` as a Git-backed stack.
6. Deploy monitoring stacks if this VPS hosts monitoring.

## Backups

Create a local backup archive:

```bash
mise run backup
```

The archive is written to:

```text
backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz
```

The archive includes:

- `skills/learned`
- `hermes_home`
- `hermes_data`
- `portainer_data`
- `grafana_data`
- `uptime_kuma_data`

### GCP Cloud Storage Backup

Use restic's Google Cloud Storage backend.

Example `/etc/hermes-platform/backup.env`:

```bash
BACKUP_ENV=prod
BACKUP_DIR=/var/backups/hermes-platform
RESTIC_REPOSITORY=gs:your-hermes-backup-bucket:/prod
RESTIC_PASSWORD=change-me
GOOGLE_PROJECT_ID=your-gcp-project-id
GOOGLE_APPLICATION_CREDENTIALS=/etc/hermes-platform/gcs-restic-key.json
RESTIC_KEEP_DAILY=7
RESTIC_KEEP_WEEKLY=4
RESTIC_KEEP_MONTHLY=6
RESTIC_FORGET=true
```

Then run:

```bash
mise run backup
```

Install the daily systemd timer on a VPS where the repo lives at
`/opt/hermes-platform`:

```bash
sudo install -d -m 0750 /etc/hermes-platform
sudo cp ops/systemd/hermes-backup.service /etc/systemd/system/
sudo cp ops/systemd/hermes-backup.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now hermes-backup.timer
```

Check the timer:

```bash
systemctl list-timers hermes-backup.timer
journalctl -u hermes-backup.service -n 100
```

## Recovery

Preview recovery without changing Docker state:

```bash
DRY_RUN=true mise run recover:vps
```

Fetch the latest archive from restic:

```bash
mise run restore:latest
```

Recover the VPS runtime from the latest restic backup:

```bash
mise run recover:vps
```

Recover from an already downloaded archive:

```bash
BACKUP_FILE=/var/backups/hermes-platform/hermes-backup-YYYYmmdd-HHMMSS.tar.gz \
mise run recover:vps
```

The recovery sequence is:

1. Confirm the repository exists, or clone `REPO_URL` into `RECOVERY_TARGET_DIR`.
2. Optionally update Git with `RECOVERY_GIT_PULL=true`.
3. Fetch the latest restic backup when `BACKUP_FILE` is not set.
4. Stop affected stacks.
5. Restore Docker volumes and `skills/learned`.
6. Start `runtime/vps/docker-compose.yml`.
7. Start Portainer Agent.
8. Start Grafana, Loki, and Uptime Kuma.
9. Print Docker Compose status.

Useful variables:

```bash
REPO_URL=https://github.com/YOUR_ORG/hermes-platform.git
RECOVERY_TARGET_DIR=/opt/hermes-platform
RECOVERY_REF=main
RECOVERY_GIT_PULL=true
RECOVERY_START_MONITORING=true
RECOVERY_START_PORTAINER_AGENT=true
RECOVERY_VERIFY=true
```

Verify recovery in Portainer:

- Target environment is reachable.
- Hermes containers are running.
- Portainer Agent is running.
- Volumes exist.
- Grafana opens.
- Uptime Kuma monitors are present.

## Monitoring

Start monitoring locally or on a VPS:

```bash
mise run monitoring:logs-up
mise run monitoring:uptime-up
```

Services:

- Grafana: `3000`
- Uptime Kuma: `3001`
- Loki: `3100`

Use Grafana for dashboards and alerting. Use Uptime Kuma for HTTP/TCP/Ping
checks. Do not expose Loki directly to the internet.

## Ports And Firewall

Recommended inbound ports:

| Host | Port | Purpose | Exposure |
| --- | --- | --- | --- |
| Management VPS | `22/tcp` | SSH | Operator IP only |
| Management VPS | `9443/tcp` | Portainer HTTPS UI | Operator IP or VPN only |
| Management VPS | `80/tcp` | ACME / HTTP redirect | Public only if needed |
| Management VPS | `443/tcp` | Reverse proxy | Public only if needed |
| Hermes VPS | `22/tcp` | SSH | Operator IP only |
| Hermes VPS | `9001/tcp` | Portainer Agent | Management VPS only |
| Monitoring VPS | `3000/tcp` | Grafana | VPN / reverse proxy only |
| Monitoring VPS | `3001/tcp` | Uptime Kuma | VPN / reverse proxy only |
| Monitoring VPS | `3100/tcp` | Loki | Do not expose |

Do not expose these directly to the public internet:

- `9000/tcp`: Portainer HTTP
- `3000/tcp`: Grafana
- `3001/tcp`: Uptime Kuma
- `3100/tcp`: Loki

GCP backup only needs outbound HTTPS:

```text
443/tcp outbound -> storage.googleapis.com
```

Example management VPS firewall:

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from YOUR_IP to any port 22 proto tcp
sudo ufw allow from YOUR_IP to any port 9443 proto tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

Example Hermes VPS firewall:

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from YOUR_IP to any port 22 proto tcp
sudo ufw allow from MANAGEMENT_VPS_IP to any port 9001 proto tcp
sudo ufw enable
```

## Delete A VPS

Destroy the selected Pulumi stack:

```bash
STACK=prod CONFIRM_DELETE=destroy mise run server:delete
```

Before deleting:

1. Confirm a recent restic backup exists.
2. Confirm the server is not the only copy of runtime data.
3. Confirm Portainer no longer needs the environment.
4. Remove the environment from Portainer after infrastructure deletion.

## Common Checks

Run full verification:

```bash
mise run ci
```

Check Docker Compose files:

```bash
mise run compose-config
```

Check backup creation:

```bash
mise run backup
```

Check recovery order without changes:

```bash
DRY_RUN=true BACKUP_FILE=backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz mise run recover:vps
```
