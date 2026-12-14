#!/usr/bin/env bash
# Install the wp-picker bundled with this monarch-shell checkout.
# The shell calls `wp-picker` from PATH, so this links the bundled copy into
# ~/.local/bin (override with BIN_DIR=/somewhere/else ./install.sh).
set -euo pipefail

SHELL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE="$SHELL_DIR/tools/wp-picker"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
TARGET="$BIN_DIR/wp-picker"

if [[ ! -f "$SOURCE" ]]; then
    echo "error: missing $SOURCE" >&2
    exit 1
fi
chmod +x "$SOURCE"
mkdir -p "$BIN_DIR"

# Replace an existing wp-picker with a link to this checkout, keeping a backup.
if [[ -e "$TARGET" || -L "$TARGET" ]]; then
    if [[ "$(readlink -f "$TARGET" 2>/dev/null || true)" == "$(readlink -f "$SOURCE")" ]]; then
        echo "already installed from this checkout: $TARGET"
    else
        BACKUP="$TARGET.bak.$(date +%Y%m%d%H%M%S)"
        mv "$TARGET" "$BACKUP"
        echo "backed up old wp-picker to $BACKUP"
        ln -s "$SOURCE" "$TARGET"
    fi
else
    ln -s "$SOURCE" "$TARGET"
fi

# Make the picker open in this shell's private wallpaper library by default.
python3 - "$SHELL_DIR/Wallpapers" <<'PY'
import json
import sys
import time
from pathlib import Path

folder = sys.argv[1]
state = Path.home() / ".config" / "wp-picker" / "state.json"
data = {}
if state.is_file():
    try:
        data = json.loads(state.read_text())
    except (OSError, ValueError):
        pass

if data.get("folder") == folder:
    print("wp-picker folder already set to", folder)
else:
    if data:
        backup = state.with_name(f"state.json.bak.{time.strftime('%Y%m%d%H%M%S')}")
        backup.write_text(state.read_text())
        print("backed up wallpaper state to", backup)
    data["folder"] = folder
    state.parent.mkdir(parents=True, exist_ok=True)
    state.write_text(json.dumps(data, indent=2) + "\n")
    print("wp-picker folder set to", folder)
PY

echo
echo "Dependencies (python3/PySide6 required for the GUI, rest optional):"
for cmd in python3 hyprctl hyprpaper mpvpaper ffmpeg matugen; do
    if command -v "$cmd" >/dev/null 2>&1; then
        printf '  ok   %s\n' "$cmd"
    else
        printf '  miss %s\n' "$cmd"
    fi
done
if python3 -c 'import PySide6' >/dev/null 2>&1; then
    echo "  ok   PySide6"
else
    echo "  miss PySide6"
fi

echo
echo "installed: $TARGET -> $SOURCE"
echo "check with: $TARGET --info"
echo "Hyprland autostart already calls ~/.local/bin/wp-picker --restore; no config change needed."
