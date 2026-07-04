#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q -b main
git -C "$TMP" config user.name "Test"
git -C "$TMP" config user.email "test@example.com"
mkdir -p "$TMP/skills/learned"
touch "$TMP/skills/learned/.keep"
git -C "$TMP" add skills/learned/.keep
git -C "$TMP" commit -q -m "init"

cat >"$TMP/skills/learned/new-skill.md" <<'EOF'
---
id: learned-test
title: Learned Test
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

OUTPUT="$(
	cd "$TMP"
	RUN_ONCE=true DRY_RUN=true LEARNED_SKILLS_PATH=skills/learned PR_BASE_BRANCH=main bash "$ROOT/apps/skill-pr-bot/main.sh"
)"

printf "%s\n" "$OUTPUT" | grep "Detected learned skill changes"
printf "%s\n" "$OUTPUT" | grep "DRY_RUN=true"
