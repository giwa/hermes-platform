#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACKUP_DIR="${BACKUP_DIR:-$ROOT/backups}"
RESTIC_RESTORE_TMP="${RESTIC_RESTORE_TMP:-}"

if [ -z "${RESTIC_REPOSITORY:-}" ]; then
	echo "RESTIC_REPOSITORY is required" >&2
	exit 2
fi
if [ -z "${RESTIC_PASSWORD:-}" ] && [ -z "${RESTIC_PASSWORD_FILE:-}" ]; then
	echo "RESTIC_PASSWORD or RESTIC_PASSWORD_FILE is required" >&2
	exit 2
fi
if ! command -v restic >/dev/null 2>&1; then
	echo "restic is required" >&2
	exit 1
fi

cleanup_tmp=""
if [ -z "$RESTIC_RESTORE_TMP" ]; then
	RESTIC_RESTORE_TMP="$(mktemp -d)"
	cleanup_tmp="$RESTIC_RESTORE_TMP"
fi
trap 'if [ -n "$cleanup_tmp" ]; then rm -rf "$cleanup_tmp"; fi' EXIT

restic restore latest --tag hermes-platform --target "$RESTIC_RESTORE_TMP"

archive="$(
	find "$RESTIC_RESTORE_TMP" -type f -name 'hermes-backup-*.tar.gz' -print |
		sort |
		tail -n 1
)"

if [ -z "$archive" ]; then
	echo "No hermes-backup-*.tar.gz archive found in latest restic snapshot" >&2
	exit 1
fi

mkdir -p "$BACKUP_DIR"
target="$BACKUP_DIR/$(basename "$archive")"
cp "$archive" "$target"
printf "%s\n" "$target"
