#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SOURCE="${1:-$ROOT/skills/learned}"
DESTINATION="${2:-$ROOT/skills/learned}"

test -d "$SOURCE"
mkdir -p "$DESTINATION"
rsync -a --delete "$SOURCE"/ "$DESTINATION"/
