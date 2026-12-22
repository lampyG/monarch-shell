pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Audio devices: pick the output (speakers, headphones, Bluetooth) and the
// microphone, with volume and mute for the microphone. Output volume and mute
// stay in SystemService, which the top bar and quick panel already use.
Singleton {
    id: root

    // Hardware nodes only; per-application streams are not devices.
    readonly property var candidates: Pipewire.nodes.values.filter(function (n) { return !n.isStream })
    PwObjectTracker { objects: root.candidates }

    // `audio` is only present once a node is tracked, which also filters out
    // video devices such as cameras.
    readonly property var sinks: candidates.filter(function (n) { return n.isSink && n.audio })
    readonly property var sources: candidates.filter(function (n) { return !n.isSink && n.audio })

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property real micVolume: source && source.audio ? source.audio.volume : 0
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false

    function label(node) {
        if (!node) return ""
        return node.description || node.nickname || node.name
    }
    function isDefaultSink(node) { return !!node && !!sink && node.id === sink.id }
    function isDefaultSource(node) { return !!node && !!source && node.id === source.id }

    function setSink(node) { if (node) Pipewire.preferredDefaultAudioSink = node }
    function setSource(node) { if (node) Pipewire.preferredDefaultAudioSource = node }

    function setMicVolume(value) {
        if (source && source.audio) source.audio.volume = Math.max(0, Math.min(1, value))
    }
    function toggleMicMute() {
        if (source && source.audio) source.audio.muted = !source.audio.muted
    }

    IpcHandler {
        target: "monarch-sound"
        function toggleMicMute() { root.toggleMicMute() }
    }
}
