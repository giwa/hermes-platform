# Local Setup

## Requirements

- Docker with Compose v2.
- Git.
- mise for tool management and task execution.
- GitHub CLI only when creating learned-skill PRs.

## Environment

Copy `.env.example` to `.env` locally. Fill secrets outside Git.

## Start Portainer

```bash
mise run portainer-up
```

Open `http://localhost:9000` and complete Portainer CE initialization.

## Start Hermes

```bash
mise run local-up
```

The first starter image runs with `HERMES_STUB_MODE=true` when no Hermes binary
is installed. Set `HERMES_STUB_MODE=false` after providing a real Hermes binary
or `HERMES_COMMAND`.

## Stop Hermes

```bash
mise run local-down
```

## Validate

```bash
mise run validate-skills
mise run compose-config
```
