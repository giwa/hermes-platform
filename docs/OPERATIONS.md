# Operations

## Daily Checks

- Confirm Hermes container is running.
- Confirm skill PR bot container is running.
- Review new learned-skill PRs.
- Confirm backups are being produced.

## Logs

Use Docker logs or Portainer logs for MVP operations.

## Restart

Use Portainer restart actions or:

```bash
mise run local-restart
```

## Learned Skill PRs

Run a one-shot PR creation locally with:

```bash
RUN_ONCE=true bash scripts/create-learned-pr.sh
```

## Backups

```bash
mise run backup
```

The command writes `backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz`.

The archive includes:

- `skills/learned`
- `hermes_home`
- `hermes_data`
- `portainer_data`
- `grafana_data`
- `uptime_kuma_data`

Runtime volumes use explicit Docker volume names so backups are stable across
Compose project names and Portainer stacks.

Set `RESTIC_REPOSITORY` to upload the local archive to a restic repository:

```bash
RESTIC_REPOSITORY=s3:s3.amazonaws.com/example-hermes-backups/prod \
RESTIC_PASSWORD=change-me \
mise run backup
```

When restic is enabled, `scripts/backup.sh` initializes the repository if
needed, uploads the new archive, and applies retention:

- `RESTIC_KEEP_DAILY`, default `7`
- `RESTIC_KEEP_WEEKLY`, default `4`
- `RESTIC_KEEP_MONTHLY`, default `6`
- `RESTIC_FORGET`, default `true`

Use a root-owned environment file for VPS backups:

```bash
sudo install -d -m 0750 /etc/hermes-platform
sudoedit /etc/hermes-platform/backup.env
```

Example `/etc/hermes-platform/backup.env`:

```bash
BACKUP_ENV=prod
BACKUP_DIR=/var/backups/hermes-platform
RESTIC_REPOSITORY=s3:s3.amazonaws.com/example-hermes-backups/prod
RESTIC_PASSWORD=change-me
AWS_ACCESS_KEY_ID=change-me
AWS_SECRET_ACCESS_KEY=change-me
```

## Restore

```bash
BACKUP_FILE=backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz mise run restore
```

Restore creates the canonical Docker volume names before unpacking archived
volume data. Stop the affected stacks before restoring.

Fetch the latest archive from restic:

```bash
mise run restore:latest
```

Restore the latest archive from restic and start the VPS runtime, Portainer
Agent, Grafana, Loki, and Uptime Kuma stacks:

```bash
mise run recover:vps
```

Use `DRY_RUN=true` to inspect the recovery sequence without changing Docker
state:

```bash
DRY_RUN=true mise run recover:vps
```

The recovery command maps to this disaster recovery flow:

1. Confirm the `hermes-platform` repository exists, or clone `REPO_URL` into
   `RECOVERY_TARGET_DIR`.
2. Optionally update Git with `RECOVERY_GIT_PULL=true`.
3. Fetch the latest restic backup when `BACKUP_FILE` is not set.
4. Stop affected stacks.
5. Restore Docker volumes and `skills/learned`.
6. Start `runtime/vps/docker-compose.yml`.
7. Start Portainer Agent and monitoring stacks.
8. Print Docker Compose status.

Useful recovery variables:

```bash
REPO_URL=https://github.com/YOUR_ORG/hermes-platform.git
RECOVERY_TARGET_DIR=/opt/hermes-platform
RECOVERY_REF=main
RECOVERY_GIT_PULL=true
RECOVERY_START_MONITORING=true
RECOVERY_START_PORTAINER_AGENT=true
RECOVERY_VERIFY=true
```

## Server Lifecycle

Add a VPS with the selected Pulumi stack:

```bash
STACK=prod mise run server:add
```

Delete a VPS with the selected Pulumi stack:

```bash
STACK=prod CONFIRM_DELETE=destroy mise run server:delete
```

For providers with an API, use the `providerApi` adapter. For providers with
SSH only, use the `sshBootstrap` adapter. After a server is added, register its
Portainer Agent from the Portainer `Environments` screen or deploy the Git-backed
stacks from the Portainer UI.

## Systemd Backup Timer

Copy the units to a VPS where the repository is checked out at
`/opt/hermes-platform`:

```bash
sudo cp ops/systemd/hermes-backup.service /etc/systemd/system/
sudo cp ops/systemd/hermes-backup.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now hermes-backup.timer
```

Inspect timer state and recent backup logs:

```bash
systemctl list-timers hermes-backup.timer
journalctl -u hermes-backup.service -n 100
```

## Monitoring

Start MVP monitoring:

```bash
mise run monitoring:uptime-up
```

Start log dashboard services:

```bash
mise run monitoring:logs-up
```

Monitor these checks:

- Hermes container up/down.
- Skill PR bot container up/down.
- Learned skill PR count.
- Restart count.
- Disk usage.
- Memory usage.

## Dependency Updates

Renovate opens reviewed dependency update PRs for GitHub Actions, Docker images,
Python dependencies, uv lockfiles, and mise-managed tools. Merge dependency
updates only after `mise run ci` passes.
