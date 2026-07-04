#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACKUP_DIR="${BACKUP_DIR:-$ROOT/backups}"
TS="$(date +%Y%m%d-%H%M%S)"
ARCHIVE="$BACKUP_DIR/hermes-backup-$TS.tar.gz"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$BACKUP_DIR"
mkdir -p "$TMP/repo" "$TMP/volumes"
cp -a "$ROOT/skills/learned" "$TMP/repo/learned"

backup_volume() {
	local volume="$1"
	local output="$TMP/volumes/$volume.tar.gz"
	if command -v docker >/dev/null 2>&1 && docker volume inspect "$volume" >/dev/null 2>&1; then
		docker run --rm \
			-v "$volume:/volume:ro" \
			-v "$TMP/volumes:/backup" \
			ubuntu:latest \
			tar -czf "/backup/$volume.tar.gz" -C /volume .
	else
		printf "volume %s not available on this host\n" "$volume" >"$output.skipped"
	fi
}

backup_volume hermes_home
backup_volume hermes_data
backup_volume portainer_data

cat >"$TMP/manifest.txt" <<EOF
created_at=$TS
repo_root=$ROOT
includes=skills/learned,hermes_home,hermes_data,portainer_data
EOF

tar -czf "$ARCHIVE" -C "$TMP" .
printf "%s\n" "$ARCHIVE"
