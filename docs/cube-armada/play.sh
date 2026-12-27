#!/usr/bin/env bash
# Open Cube Armada in Godot and start the game.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
GODOT_BIN="${GODOT:-}"
if [[ -z "$GODOT_BIN" ]]; then
  for candidate in godot godot4 Godot Godot_v4.6-stable_linux.x86_64 Godot_v4.6.3-stable_linux.x86_64; do
    if command -v "$candidate" >/dev/null 2>&1; then
      GODOT_BIN="$candidate"
      break
    fi
  done
fi
if [[ -z "$GODOT_BIN" ]]; then
  for candidate in \
    "$HOME/godot/godot" \
    "$HOME/Godot/godot" \
    "/Applications/Godot.app/Contents/MacOS/Godot" \
    "/usr/local/bin/godot" \
    "/opt/godot/godot"; do
    if [[ -x "$candidate" ]]; then
      GODOT_BIN="$candidate"
      break
    fi
  done
fi
if [[ -z "$GODOT_BIN" ]]; then
  echo "Godot 4.6 was not found on PATH."
  echo "Install Godot 4.6, then open: $ROOT/project.godot"
  echo "Or run: GODOT=/path/to/godot $ROOT/play.sh"
  exit 1
fi
exec "$GODOT_BIN" --path "$ROOT" "$@"
