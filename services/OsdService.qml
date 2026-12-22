pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Shows the pill whenever volume or brightness changes and quick access is closed.
Singleton {
    id: root
    property bool shown: false
    property string kind: "volume"
    // Referenced here so PowerService has probed the backlight before the first key press.
    readonly property bool hasBacklight: PowerService.brightnessAvailable

    // False during startup and device switches, when levels change on their own.
    property bool armed: false
    Timer { id: arm; interval: 1500; running: true; onTriggered: root.armed = true }

    Connections {
        target: SystemService
        function onSinkChanged() { root.armed = false; arm.restart() }
        function onVolumeChanged() { if (root.armed) root.show("volume") }
        function onMutedChanged() { if (root.armed) root.show("volume") }
    }

    // PowerService only polls every 5 s, too slow to follow the keys. Read the
    // kernel's backlight value directly and keep PowerService in step with it.
    property string backlight: ""
    property int backlightMax: 0
    property int lastRaw: -1

    Process {
        running: true
        command: ["sh", "-c", 'for d in /sys/class/backlight/*; do [ -r "$d/brightness" ] || continue; '
            + 'echo "$d $(cat "$d/max_brightness")"; break; done']
        stdout: StdioCollector {
            onStreamFinished: {
                var f = text.trim().split(" ")
                if (f.length !== 2) return
                root.backlightMax = parseInt(f[1])
                root.backlight = f[0]
            }
        }
    }

    FileView {
        id: level
        path: root.backlight ? root.backlight + "/brightness" : ""
        printErrors: false
        onLoaded: {
            var raw = parseInt(text())
            if (isNaN(raw) || raw === root.lastRaw || root.backlightMax <= 0) return
            var first = root.lastRaw < 0
            root.lastRaw = raw
            PowerService.brightness = Math.round(raw * 100 / root.backlightMax) / 100
            if (!first) root.show("brightness")
        }
    }

    Timer {
        interval: 150
        repeat: true
        running: root.backlight !== ""
        onTriggered: level.reload()
    }
    // Quick access has its own sliders, so get out of the way when it opens.
    Connections {
        target: ShellState
        function onQuickOpenChanged() { if (ShellState.quickOpen) root.shown = false }
    }

    function show(what) {
        if (ShellState.quickOpen) return
        kind = what
        shown = true
        hide.restart()
    }

    Timer { id: hide; interval: 1600; onTriggered: root.shown = false }

    IpcHandler {
        target: "monarch-osd"
        function volumeUp() { SystemService.setVolume(SystemService.volume + 0.05); root.show("volume") }
        function volumeDown() { SystemService.setVolume(SystemService.volume - 0.05); root.show("volume") }
        function mute() { SystemService.toggleMute(); root.show("volume") }
        function brightnessUp() { PowerService.stepBrightness(0.05) }
        function brightnessDown() { PowerService.stepBrightness(-0.05) }
    }
}
