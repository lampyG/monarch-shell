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
if command -v python3 >/dev/null 2>&1; then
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
else
    echo "python3 not found: skipped setting the wallpaper folder"
fi

# Report what is installed. Nothing is installed or changed here.
MISSING_REQUIRED=0

check() { # level, command, what needs it
    if command -v "$2" >/dev/null 2>&1; then
        printf '  ok   %s\n' "$2"
    else
        printf '  miss %-18s %s\n' "$2" "$3"
        if [[ "$1" == required ]]; then MISSING_REQUIRED=1; fi
    fi
}

echo
echo "Required:"
check required hyprctl "Hyprland control"
if command -v qs >/dev/null 2>&1 || command -v quickshell >/dev/null 2>&1; then
    echo "  ok   quickshell"
else
    echo "  miss quickshell         runs the shell"
    MISSING_REQUIRED=1
fi

echo
echo "Shell features (optional):"
check optional nmcli           "Wi-Fi"
check optional bluetoothctl    "Bluetooth (BlueZ)"
check optional wpctl           "audio (PipeWire / WirePlumber)"
check optional cliphist        "clipboard history"
check optional wl-copy         "clipboard (wl-clipboard)"
check optional wl-paste        "clipboard (wl-clipboard)"
check optional brightnessctl   "screen and keyboard backlight"
check optional powerprofilesctl "power modes (power-profiles-daemon)"
check optional hyprsunset      "night light"
check optional notify-send     "low-battery alerts (libnotify)"
check optional grim            "lock screen background, screenshots"
check optional slurp           "region recording"
check optional wf-recorder     "screen recording"
check optional cava            "audio visualizer widget"
check optional matugen         "wallpaper-based colours"

echo
echo "Wallpapers:"
check optional python3         "wp-picker"
if python3 -c 'import PySide6' >/dev/null 2>&1; then
    echo "  ok   PySide6"
else
    echo "  miss PySide6            wp-picker window"
fi
check optional ffmpeg          "video thumbnails and colours"

# The shell draws wallpapers itself; video ones need the Qt 6 Multimedia module.
QT_QML="$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null || true)"
if [[ -d "${QT_QML:-/usr/lib/qt6/qml}/QtMultimedia" ]]; then
    echo "  ok   QtMultimedia"
else
    echo "  miss QtMultimedia       video wallpapers (qt6-multimedia)"
fi
if python3 -c 'import cv2, numpy' >/dev/null 2>&1; then
    echo "  ok   OpenCV + NumPy"
else
    echo "  miss OpenCV + NumPy     ASCII wallpaper mode"
fi
check optional zenity          "file chooser of the ASCII media widget"

echo
echo "Only for wp-picker when the shell is not running:"
check optional hyprpaper       "still wallpapers"
check optional mpvpaper        "video wallpapers"

if command -v fc-list >/dev/null 2>&1 && ! fc-list | grep -i 'JetBrainsMono Nerd Font' >/dev/null; then
    echo
    echo "Font missing: JetBrainsMono Nerd Font (icons will not render correctly)"
fi

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) echo; echo "warning: $BIN_DIR is not on PATH; the shell will not find wp-picker" ;;
esac

echo
echo "installed: $TARGET -> $SOURCE"
echo "check with: $TARGET --info"
echo "run the shell: qs -p \"$SHELL_DIR\""
echo "autostart and keybinds: see README.md (this script does not edit your Hyprland config)"
if [[ "$MISSING_REQUIRED" == 1 ]]; then
    echo
    echo "warning: required tools are missing, see above"
fi
