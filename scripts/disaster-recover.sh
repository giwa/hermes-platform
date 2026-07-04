#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
RECOVERY_TARGET_DIR="${RECOVERY_TARGET_DIR:-$ROOT}"
RECOVERY_REF="${RECOVERY_REF:-main}"
RECOVERY_START_MONITORING="${RECOVERY_START_MONITORING:-true}"
RECOVERY_START_PORTAINER_AGENT="${RECOVERY_START_PORTAINER_AGENT:-true}"
RECOVERY_STOP_BEFORE_RESTORE="${RECOVERY_STOP_BEFORE_RESTORE:-true}"
RECOVERY_VERIFY="${RECOVERY_VERIFY:-true}"
DRY_RUN="${DRY_RUN:-false}"

run_cmd() {
	if [ "$DRY_RUN" = "true" ]; then
		printf "DRY_RUN: %q" "$1"
		shift
		for arg in "$@"; do
			printf " %q" "$arg"
		done
		printf "\n"
	else
		"$@"
	fi
}

require_repo() {
	if [ -d "$RECOVERY_TARGET_DIR/.git" ]; then
		return 0
	fi
	if [ -z "${REPO_URL:-}" ]; then
		echo "REPO_URL is required when RECOVERY_TARGET_DIR is not an existing git repository" >&2
		exit 2
	fi
	run_cmd git clone --branch "$RECOVERY_REF" "$REPO_URL" "$RECOVERY_TARGET_DIR"
}

compose_down_if_present() {
	local file="$1"
	if [ -f "$file" ]; then
		run_cmd docker compose -f "$file" down
	fi
}

compose_up_if_present() {
	local file="$1"
	if [ -f "$file" ]; then
		run_cmd docker compose -f "$file" up -d
	fi
}

require_repo
cd "$RECOVERY_TARGET_DIR"

if [ "${RECOVERY_GIT_PULL:-false}" = "true" ] && [ -d .git ]; then
	run_cmd git fetch origin "$RECOVERY_REF"
	run_cmd git checkout "$RECOVERY_REF"
	run_cmd git pull --ff-only origin "$RECOVERY_REF"
fi

if [ -z "${BACKUP_FILE:-}" ] && [ "$DRY_RUN" = "true" ]; then
	BACKUP_FILE="$RECOVERY_TARGET_DIR/backups/hermes-backup-latest.tar.gz"
	echo "DRY_RUN: would fetch latest backup with scripts/restore-latest-from-restic.sh"
elif [ -z "${BACKUP_FILE:-}" ]; then
	BACKUP_FILE="$(bash scripts/restore-latest-from-restic.sh)"
fi

if [ "$RECOVERY_STOP_BEFORE_RESTORE" = "true" ]; then
	compose_down_if_present runtime/monitoring/loki-grafana-compose.yml
	compose_down_if_present runtime/monitoring/uptime-kuma-compose.yml
	compose_down_if_present runtime/vps/docker-compose.yml
fi

run_cmd bash scripts/restore.sh "$BACKUP_FILE"

compose_up_if_present runtime/vps/docker-compose.yml

if [ "$RECOVERY_START_PORTAINER_AGENT" = "true" ]; then
	compose_up_if_present runtime/vps/portainer-agent-compose.yml
fi

if [ "$RECOVERY_START_MONITORING" = "true" ]; then
	compose_up_if_present runtime/monitoring/loki-grafana-compose.yml
	compose_up_if_present runtime/monitoring/uptime-kuma-compose.yml
fi

if [ "$RECOVERY_VERIFY" = "true" ]; then
	run_cmd docker compose -f runtime/vps/docker-compose.yml ps
	if [ "$RECOVERY_START_PORTAINER_AGENT" = "true" ]; then
		run_cmd docker compose -f runtime/vps/portainer-agent-compose.yml ps
	fi
	if [ "$RECOVERY_START_MONITORING" = "true" ]; then
		run_cmd docker compose -f runtime/monitoring/loki-grafana-compose.yml ps
		run_cmd docker compose -f runtime/monitoring/uptime-kuma-compose.yml ps
	fi
fi
