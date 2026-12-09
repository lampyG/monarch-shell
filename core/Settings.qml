pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Persisted settings. Theme reads `data.*`, so changes apply to every surface
// and to the shader immediately.
Singleton {
    id: root
    readonly property alias data: store.adapter

    function set(key, value) {
        if (key === "frameThickness" || key === "thickness") data.frameThickness = Math.max(4, Math.min(40, Number(value) || 12))
        else if (key === "frameRounding" || key === "rounding") data.frameRounding = Math.max(0, Math.min(120, Number(value) || 34))
        else if (key === "gap") data.gap = Math.max(0, Math.min(120, Number(value) || 38))
        else if (key === "flare") data.flare = Math.max(0, Math.min(120, Number(value) || 46))
        else if (key === "reduceMotion") data.reduceMotion = !!value
        else if (key === "hideContour" || key === "hideCountour") data.hideContour = !!value
        else if (key === "shellTransparency" || key === "transparency")
            data.shellTransparency = Math.max(0, Math.min(1, Number(value) || 0))
        else if (key === "accent") data.accent = String(value)
        else if (key === "theme") data.theme = value === "glass" ? "glass" : "monarch"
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
            property real shellTransparency: 0.0
            property string accent: "#9bb4ff"
            property string theme: "monarch"
        }
    }
    Timer { id: saveTimer; interval: 40; onTriggered: store.writeAdapter() }
}
