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

## Restore

```bash
BACKUP_FILE=backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz mise run restore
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
