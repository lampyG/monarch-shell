pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Persisted settings. Theme reads `data.*`, so changes apply to every surface
// and to the shader immediately.
Singleton {
    id: root
    readonly property alias data: store.adapter

    // Clamp to [min, max]; fall back only when the value is not a number
    // (so a legitimate 0 is kept).
    function clamp(value, min, max, fallback) {
        var n = Number(value)
        return isFinite(n) ? Math.max(min, Math.min(max, n)) : fallback
    }

    // Keep in sync with Motion.curves (theme/Motion.qml).
    readonly property var popupCurves: ["default", "jelly", "soft", "snappy", "fast",
        "smooth", "easeInOut", "overshoot", "bounce", "linear"]

    function set(key, value) {
        if (key === "frameThickness" || key === "thickness") data.frameThickness = clamp(value, 4, 40, 12)
        else if (key === "frameRounding" || key === "rounding") data.frameRounding = clamp(value, 0, 120, 34)
        else if (key === "gap") data.gap = clamp(value, 0, 120, 38)
        else if (key === "flare") data.flare = clamp(value, 0, 120, 46)
        else if (key === "reduceMotion") data.reduceMotion = !!value
        else if (key === "hideContour") data.hideContour = !!value
        else if (key === "materialShapes") data.materialShapes = !!value
        else if (key === "shellTransparency" || key === "transparency")
            data.shellTransparency = clamp(value, 0, 1, 0)
        else if (key === "accent") {
            if (/^#[0-9a-fA-F]{6}$/.test(String(value))) data.accent = String(value)
            else console.warn("monarch-shell: ignoring invalid accent colour:", value)
        }
        else if (key === "popupCurve") {
            if (popupCurves.indexOf(String(value)) >= 0) data.popupCurve = String(value)
            else console.warn("monarch-shell: ignoring unknown popup curve:", value)
        }
        else if (key === "popupDuration") data.popupDuration = clamp(value, 120, 900, 380)
        else if (key === "bounceStrength") data.bounceStrength = clamp(value, 0, 2, 1)
        else if (key === "bounceWobble") data.bounceWobble = clamp(value, 0, 1, 0.5)
        else if (key === "bounceSpeed") data.bounceSpeed = clamp(value, 0.5, 2, 1)
        else if (key === "theme") data.theme = value === "glass" ? "glass" : "monarch"
        else {
            console.warn("monarch-shell: unknown setting:", key)
            return
        }
        save()
    }
    function save() { saveTimer.restart() }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/settings.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) return
            console.warn("monarch-shell: settings read failed:", error)
        }
        adapter: JsonAdapter {
            property int schemaVersion: 1
            property real frameThickness: 12
            property real frameRounding: 34
            property real gap: 38
            property real flare: 46
            property bool reduceMotion: false
            property bool hideContour: false
            property bool materialShapes: true
            property real shellTransparency: 0.0
            property string accent: "#9bb4ff"
            property string theme: "monarch"
            property string popupCurve: "default"
            property real popupDuration: 380
            property real bounceStrength: 1.0
            property real bounceWobble: 0.5
            property real bounceSpeed: 1.0
        }
    }
    Timer { id: saveTimer; interval: 40; onTriggered: store.writeAdapter() }
}
