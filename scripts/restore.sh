#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
	echo "Usage: scripts/restore.sh path/to/hermes-backup.tar.gz" >&2
	exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
ARCHIVE="$1"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

test -f "$ARCHIVE"
tar -xzf "$ARCHIVE" -C "$TMP"

if [ -d "$TMP/repo/learned" ]; then
	mkdir -p "$ROOT/skills"
	rm -rf "$ROOT/skills/learned"
	cp -a "$TMP/repo/learned" "$ROOT/skills/learned"
fi

restore_volume() {
	local volume="$1"
	local archive="$TMP/volumes/$volume.tar.gz"
	if [ ! -f "$archive" ]; then
		return 0
	fi
	if ! command -v docker >/dev/null 2>&1; then
		echo "docker is required to restore volume $volume" >&2
		return 1
	fi
	docker volume create "$volume" >/dev/null
	docker run --rm \
		-v "$volume:/volume" \
		-v "$TMP/volumes:/backup:ro" \
		ubuntu:latest \
		bash -lc "rm -rf /volume/* && tar -xzf /backup/$volume.tar.gz -C /volume"
}

restore_volume hermes_home
restore_volume hermes_data
restore_volume portainer_data
restore_volume grafana_data
restore_volume uptime_kuma_data
