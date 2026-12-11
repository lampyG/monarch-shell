pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// All system access lives here: audio, Wi-Fi state and keyboard layout.
// Widgets only read properties and call functions.
Singleton {
    id: root

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    function setVolume(value) {
        if (!sink || !sink.audio) return
        var v = Math.max(0, Math.min(1, value))
        sink.audio.volume = v
        // Raising the volume while muted should be audible, as in any mixer.
        if (v > 0 && sink.audio.muted) sink.audio.muted = false
    }
    function toggleMute() {
        if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
    }

    property bool wifiOn: true
    property string wifiSsid: ""
    property string kbLayout: "US"

    function toggleWifi() { runner.exec(["nmcli", "radio", "wifi", "toggle"]) }
    function cycleLayout() { runner.exec(["hyprctl", "switchxkblayout", "current", "next"]) }
    function exec(command) { runner.exec(command) }

    Process {
        id: wifiProbe
        command: ["sh", "-c", "nmcli -t -f WIFI radio; nmcli -t -f active,ssid dev wifi | grep '^yes:' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                if (lines.length > 0) root.wifiOn = lines[0].trim() === "enabled"
                root.wifiSsid = lines.length > 1 && lines[1].indexOf(":") >= 0
                    ? lines[1].slice(lines[1].indexOf(":") + 1).trim() : ""
            }
        }
    }

    Process {
        id: kbProbe
        command: ["hyprctl", "getoption", "input:kb_layout"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    if (lines[i].indexOf("str:") === 0)
                        root.kbLayout = lines[i].slice(4).trim().toUpperCase()
                }
            }
        }
    }

    Process { id: runner }

    Timer {
        interval: 10000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!wifiProbe.running) wifiProbe.running = true
            if (!kbProbe.running) kbProbe.running = true
        }
    }
}
