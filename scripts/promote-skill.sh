#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 3 ]; then
	echo "Usage: scripts/promote-skill.sh SOURCE_SKILL TARGET_LAYER TARGET_RELATIVE_PATH" >&2
	exit 2
fi

SOURCE="$1"
TARGET_LAYER="$2"
TARGET_RELATIVE_PATH="$3"

case "$TARGET_LAYER" in
core | team) ;;
*)
	echo "TARGET_LAYER must be core or team" >&2
	exit 2
	;;
esac

test -f "$SOURCE"
TARGET="skills/$TARGET_LAYER/$TARGET_RELATIVE_PATH"
mkdir -p "$(dirname "$TARGET")"

python - "$SOURCE" "$TARGET" "$TARGET_LAYER" <<'PY'
from pathlib import Path
import sys

source = Path(sys.argv[1])
target = Path(sys.argv[2])
layer = sys.argv[3]
text = source.read_text(encoding="utf-8")
if "\nlayer: learned\n" in text:
    text = text.replace("\nlayer: learned\n", f"\nlayer: {layer}\n", 1)
if "\nstatus: draft\n" in text:
    text = text.replace("\nstatus: draft\n", "\nstatus: active\n", 1)
target.write_text(text, encoding="utf-8")
PY

echo "Promoted $SOURCE to $TARGET"
echo "Update skills/catalog/catalog.yaml and run: mise run validate-skills"
