# Architecture

## Source Of Truth

Git is the source of truth. Hermes can learn in `skills/learned`, but only
reviewed GitHub PRs can promote learned knowledge to `skills/team` or
`skills/core`.

## Runtime Flow

1. Operators deploy Docker Compose through local Docker or Portainer CE.
2. The Hermes container mounts core and team skills read-only.
3. The Hermes container mounts learned skills read-write.
4. The skill PR bot detects learned-skill changes and opens GitHub PRs.
5. Humans review, reject, or promote learned changes.

## Control Plane

Portainer CE manages stack deployment, logs, restart, and remote Docker hosts.
Hermes containers continue running if Portainer is unavailable.
