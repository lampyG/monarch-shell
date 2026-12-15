pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Bluetooth

// All system access lives here: audio, Wi-Fi, Bluetooth, battery and keyboard layout.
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

    // UPower's aggregate device; it is null on machines without a battery.
    readonly property var battery: UPower.displayDevice
    readonly property bool batteryAvailable: battery !== null && battery !== undefined
        && battery.percentage > 0
    // UPower reports a 0..1 fraction, not 0..100.
    readonly property int batteryPercent: battery ? Math.round(battery.percentage * 100) : 0
    readonly property bool batteryCharging: battery && (
        battery.state === UPowerDeviceState.Charging
        || battery.state === UPowerDeviceState.FullyCharged)
    readonly property string batteryGlyph: batteryCharging ? "\uf1e6"
        : batteryPercent >= 75 ? "\uf240"
        : batteryPercent >= 50 ? "\uf241"
        : batteryPercent >= 25 ? "\uf242"
        : batteryPercent >= 10 ? "\uf243" : "\uf244"

    property bool wifiOn: true
    property string wifiSsid: ""
    // Active keymap name as Hyprland reports it, e.g. "English (US)".
    property string kbLayout: ""
    readonly property string kbCode: {
        if (kbLayout === "") return "??"
        if (kbLayout.startsWith("English")) return "EN"
        if (kbLayout.startsWith("Ukrainian")) return "UA"
        if (kbLayout.startsWith("Russian")) return "RU"
        return kbLayout.substring(0, 2).toUpperCase()
    }

    function toggleWifi() { runner.exec(["nmcli", "radio", "wifi", "toggle"]) }

    // BlueZ adapter from Quickshell's Bluetooth singleton. `enabled` is a
    // writable property, so toggling it needs no external process.
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: btAdapter ? btAdapter.enabled : false
    function toggleBluetooth() {
        if (btAdapter) btAdapter.enabled = !btAdapter.enabled
    }

    function cycleLayout() { runner.exec(["hyprctl", "switchxkblayout", "all", "next"]) }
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
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var keyboards = JSON.parse(text).keyboards
                    var main = keyboards.find(function(k) { return k.main }) || keyboards[0]
                    root.kbLayout = main.active_keymap
                } catch (e) {
                    root.kbLayout = ""
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout" && !kbProbe.running) kbProbe.running = true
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
