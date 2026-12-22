pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// ASCII wallpaper mode: keeps other wallpaper daemons stopped while it is on,
// and hands the wallpapers back to wp-picker when it is turned off.
Singleton {
    id: root
    readonly property bool enabled: Settings.data.asciiWallpaper

    function picks() {
        try { return JSON.parse(Settings.data.asciiWallpapers) || {} }
        catch (e) { return {} }
    }

    function pick(monitor, path) {
        var m = picks()
        m[monitor] = path
        Settings.data.asciiWallpapers = JSON.stringify(m)
        Settings.save()
        updatePalette(path)
    }

    // wp-picker is skipped while ASCII is on, so run Matugen here, on the
    // original wallpaper (a video or GIF needs one frame pulled out first).
    function updatePalette(path) {
        palette.exec(["sh", "-c",
            'src=$1; '
            + 'case "$src" in *.[mM][pP]4|*.[mM][kK][vV]|*.[wW][eE][bB][mM]|*.[mM][oO][vV]|*.[aA][vV][iI]|*.[gG][iI][fF]) '
            + 'd=$(mktemp -d) || exit 1; trap \'rm -rf "$d"\' EXIT; '
            + 'ffmpeg -loglevel error -i "$src" -frames:v 1 "$d/frame.jpg" || exit 1; src=$d/frame.jpg;; esac; '
            + 'matugen image --source-color-index 0 "$src"',
            "sh", path])
    }

    function stopDaemons() {
        if (!killer.running) killer.running = true
    }

    function takeOver() {
        stopDaemons()
        retry.tries = 0
        retry.restart()
    }

    // Covers a shell start where the setting is already on.
    Component.onCompleted: if (enabled) takeOver()

    onEnabledChanged: {
        if (enabled) {
            takeOver()
        } else {
            retry.stop()
            restore()
        }
    }

    function restore() {
        var m = picks()
        var cmd = ["sh", "-c",
            'while [ $# -gt 1 ]; do wp-picker --set "$2" --monitor "$1"; shift 2; done', "sh"]
        for (var i = 0; i < Quickshell.screens.length; i++) {
            var name = Quickshell.screens[i].name
            var path = m[name] || WallpaperService.savedFor(name)
            if (path) cmd.push(name, path)
        }
        Settings.data.asciiWallpapers = "{}"
        Settings.save()
        Quickshell.execDetached(cmd)
    }

    Process {
        id: palette
        stderr: StdioCollector { id: paletteErrors }
        onExited: function(code) {
            if (code !== 0) console.warn("monarch-shell: matugen failed:", code, paletteErrors.text)
        }
    }

    Process {
        id: killer
        command: ["sh", "-c",
            "systemctl --user stop hyprpaper.service 2>/dev/null; "
            + "pkill -x 'mpvpaper|mpvpaper-holder|hyprpaper|swaybg|swww-daemon|awww-daemon'; true"]
    }

    // Login autostarts can launch a daemon after the shell, so check again.
    Timer {
        id: retry
        property int tries: 0
        interval: 4000
        repeat: true
        onTriggered: {
            root.stopDaemons()
            if (++tries >= 4) stop()
        }
    }
}
