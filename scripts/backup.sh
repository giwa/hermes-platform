#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACKUP_DIR="${BACKUP_DIR:-$ROOT/backups}"
BACKUP_ENV="${BACKUP_ENV:-local}"
TS="$(date +%Y%m%d-%H%M%S)"
ARCHIVE="$BACKUP_DIR/hermes-backup-$TS.tar.gz"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$BACKUP_DIR"
mkdir -p "$TMP/repo" "$TMP/volumes"
cp -a "$ROOT/skills/learned" "$TMP/repo/learned"

resolve_volume() {
	local volume="$1"
	local candidate
	for candidate in "$volume" "local_$volume" "vps_$volume"; do
		if docker volume inspect "$candidate" >/dev/null 2>&1; then
			printf "%s\n" "$candidate"
			return 0
		fi
	done
	return 1
}

backup_volume() {
	local volume="$1"
	local output="$TMP/volumes/$volume.tar.gz"
	local source_volume
	if command -v docker >/dev/null 2>&1 && source_volume="$(resolve_volume "$volume")"; then
		docker run --rm \
			-v "$source_volume:/volume:ro" \
			-v "$TMP/volumes:/backup" \
			ubuntu:latest \
			tar -czf "/backup/$volume.tar.gz" -C /volume .
		printf "%s=%s\n" "$volume" "$source_volume" >>"$TMP/volume-map.txt"
	else
		printf "volume %s not available on this host\n" "$volume" >"$output.skipped"
	fi
}

backup_volume hermes_home
backup_volume hermes_data
backup_volume portainer_data
backup_volume grafana_data
backup_volume uptime_kuma_data

cat >"$TMP/manifest.txt" <<EOF
created_at=$TS
repo_root=$ROOT
backup_env=$BACKUP_ENV
includes=skills/learned,hermes_home,hermes_data,portainer_data,grafana_data,uptime_kuma_data
EOF

tar -czf "$ARCHIVE" -C "$TMP" .

if [ -n "${RESTIC_REPOSITORY:-}" ]; then
	if ! command -v restic >/dev/null 2>&1; then
		echo "RESTIC_REPOSITORY is set but restic is not installed" >&2
		exit 1
	fi
	if [ -z "${RESTIC_PASSWORD:-}" ] && [ -z "${RESTIC_PASSWORD_FILE:-}" ]; then
		echo "RESTIC_PASSWORD or RESTIC_PASSWORD_FILE is required when RESTIC_REPOSITORY is set" >&2
		exit 1
	fi
	if ! restic snapshots >/dev/null 2>&1; then
		restic init
	fi
	restic backup "$ARCHIVE" --tag hermes-platform --tag "$BACKUP_ENV"
	if [ "${RESTIC_FORGET:-true}" = "true" ]; then
		restic forget \
			--tag hermes-platform \
			--keep-daily "${RESTIC_KEEP_DAILY:-7}" \
			--keep-weekly "${RESTIC_KEEP_WEEKLY:-4}" \
			--keep-monthly "${RESTIC_KEEP_MONTHLY:-6}" \
			--prune
	fi
fi

printf "%s\n" "$ARCHIVE"
