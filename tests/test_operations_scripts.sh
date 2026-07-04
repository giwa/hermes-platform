#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

bash -n "$ROOT/scripts/backup.sh"
bash -n "$ROOT/scripts/restore.sh"
bash -n "$ROOT/scripts/restore-latest-from-restic.sh"
bash -n "$ROOT/scripts/disaster-recover.sh"
bash -n "$ROOT/scripts/sync-learned-skills.sh"
bash -n "$ROOT/scripts/promote-skill.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/skills/learned/examples" "$TMP/skills/team/engineering" "$TMP/skills/catalog"
cat >"$TMP/skills/learned/examples/promote-me.md" <<'EOF'
---
id: promote-me
title: Promote Me
version: 0.1.0
layer: learned
owner: hermes
tags:
  - test
risk: low
status: draft
---

# Purpose

Test.
EOF
cat >"$TMP/skills/catalog/catalog.yaml" <<'EOF'
skills: []
EOF

(cd "$TMP" && "$ROOT/scripts/promote-skill.sh" skills/learned/examples/promote-me.md team engineering/promote-me.md)
test -f "$TMP/skills/team/engineering/promote-me.md"
grep "layer: team" "$TMP/skills/team/engineering/promote-me.md"
