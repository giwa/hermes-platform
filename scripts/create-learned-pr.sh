#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"

PR_BODY_TEMPLATE="$REPO_DIR/apps/skill-pr-bot/pr_body_template.md"
export REPO_DIR PR_BODY_TEMPLATE

bash "$REPO_DIR/apps/skill-pr-bot/main.sh"
