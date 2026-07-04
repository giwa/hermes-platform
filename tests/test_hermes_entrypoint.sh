#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/opt/hermes/skills/core" "$TMP/opt/hermes/skills/team" "$TMP/var/hermes/skills/learned" "$TMP/opt/hermes/profiles/cto"
cat >"$TMP/opt/hermes/profiles/cto/SOUL.md" <<'EOF'
# Test CTO
EOF
cat >"$TMP/opt/hermes/profiles/cto/config.yaml" <<'EOF'
profile: cto
EOF

HERMES_HOME="$TMP/home/hermes/.hermes" \
	HERMES_PROFILE=cto \
	HERMES_STUB_MODE=true \
	HERMES_TEST_ROOT="$TMP" \
	bash "$ROOT/apps/hermes/entrypoint.sh" --test-init-only

test -L "$TMP/home/hermes/.hermes/skills/core"
test -L "$TMP/home/hermes/.hermes/skills/team"
test -L "$TMP/home/hermes/.hermes/skills/learned"
test -f "$TMP/home/hermes/.hermes/SOUL.md"
test -f "$TMP/home/hermes/.hermes/config.yaml"
