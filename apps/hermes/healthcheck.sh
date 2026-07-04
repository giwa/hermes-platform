#!/usr/bin/env bash
set -euo pipefail

HERMES_HOME="${HERMES_HOME:-/home/hermes/.hermes}"

test -d "$HERMES_HOME"
test -L "$HERMES_HOME/skills/core"
test -L "$HERMES_HOME/skills/team"
test -L "$HERMES_HOME/skills/learned"
test -w "$HERMES_HOME/skills/learned"
