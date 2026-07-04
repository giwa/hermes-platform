#!/usr/bin/env bash
set -euo pipefail

ROOT_PREFIX="${HERMES_TEST_ROOT:-}"
HERMES_HOME="${HERMES_HOME:-/home/hermes/.hermes}"
PROFILE="${HERMES_PROFILE:-cto}"

path_with_root() {
	printf "%s%s\n" "$ROOT_PREFIX" "$1"
}

CORE_PATH="$(path_with_root /opt/hermes/skills/core)"
TEAM_PATH="$(path_with_root /opt/hermes/skills/team)"
LEARNED_PATH="$(path_with_root /var/hermes/skills/learned)"
PROFILES_PATH="$(path_with_root /opt/hermes/profiles)"

mkdir -p "$HERMES_HOME/skills" "$LEARNED_PATH" "$(path_with_root /var/hermes/data)"

ln -sfn "$CORE_PATH" "$HERMES_HOME/skills/core"
ln -sfn "$TEAM_PATH" "$HERMES_HOME/skills/team"
ln -sfn "$LEARNED_PATH" "$HERMES_HOME/skills/learned"

if [ -d "$PROFILES_PATH/$PROFILE" ]; then
	cp -n "$PROFILES_PATH/$PROFILE/SOUL.md" "$HERMES_HOME/SOUL.md" 2>/dev/null || true
	cp -n "$PROFILES_PATH/$PROFILE/config.yaml" "$HERMES_HOME/config.yaml" 2>/dev/null || true
fi

if [ "${1:-}" = "--test-init-only" ]; then
	exit 0
fi

if [ "${HERMES_STUB_MODE:-false}" = "true" ] && ! command -v hermes >/dev/null 2>&1; then
	echo "Hermes binary not found; running explicit stub mode."
	exec sleep infinity
fi

if [ -n "${HERMES_COMMAND:-}" ]; then
	exec bash -lc "$HERMES_COMMAND"
fi

exec hermes
