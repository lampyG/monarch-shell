pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Util.js" as Util
import "MotionData.js" as MotionData
import "Search.js" as Search
import "Pfp.js" as Pfp

// Persisted settings. Theme reads `data.*`, so changes apply to every surface
// and to the shader immediately.
Singleton {
    id: root
    readonly property alias data: store.adapter

    // Same vocabulary as Motion.curves (core/MotionData.js).
    readonly property var popupCurves: MotionData.curveKeys()

    function set(key, value) {
        if (key === "frameThickness" || key === "thickness") data.frameThickness = Util.clamp(value, 4, 40, 12)
        else if (key === "frameRounding" || key === "rounding") data.frameRounding = Util.clamp(value, 0, 120, 34)
        else if (key === "gap") data.gap = Util.clamp(value, 0, 120, 38)
        else if (key === "flare") data.flare = Util.clamp(value, 0, 120, 46)
        else if (key === "reduceMotion") data.reduceMotion = !!value
        else if (key === "frameEnabled") data.frameEnabled = !!value
        else if (key === "darkMode") data.darkMode = !!value
        else if (key === "matugenEnabled") data.matugenEnabled = !!value
        else if (key === "hideContour") data.hideContour = !!value
        else if (key === "materialShapes") data.materialShapes = !!value
        else if (key === "shellTransparency" || key === "transparency")
            data.shellTransparency = Util.clamp(value, 0, 1, 0)
        else if (key === "accent") {
            if (/^#[0-9a-fA-F]{6}$/.test(String(value))) data.accent = String(value)
            else console.warn("monarch-shell: ignoring invalid accent colour:", value)
        }
        else if (key === "popupCurve") {
            if (popupCurves.indexOf(String(value)) >= 0) data.popupCurve = String(value)
            else console.warn("monarch-shell: ignoring unknown popup curve:", value)
        }
        else if (key === "popupDuration") data.popupDuration = Util.clamp(value, 120, 900, 380)
        else if (key === "bounceStrength") data.bounceStrength = Util.clamp(value, 0, 2, 1)
        else if (key === "bounceWobble") data.bounceWobble = Util.clamp(value, 0, 1, 0.5)
        else if (key === "bounceSpeed") data.bounceSpeed = Util.clamp(value, 0.5, 2, 1)
        else if (key === "launcherRecents") data.launcherRecents = JSON.stringify(Search.sanitizeRecents(String(value)))
        else if (key === "overviewStyle") { if (["spring","ease","none"].indexOf(String(value)) >= 0) data.overviewStyle = String(value) }
        else if (key === "overviewDuration") data.overviewDuration = Util.clamp(value, 120, 900, 320)
        else if (key === "overviewCardWidth") data.overviewCardWidth = Util.clamp(value, 200, 480, 300)
        else if (key === "overviewDensity") { if (["compact","cozy","roomy"].indexOf(String(value)) >= 0) data.overviewDensity = String(value) }
        else if (key === "overviewPreviews") { if (["live","static","icons"].indexOf(String(value)) >= 0) data.overviewPreviews = String(value) }
        else if (key === "overviewDim") data.overviewDim = Util.clamp(value, 0, 0.9, 0.5)
        else if (key === "overviewBlur") data.overviewBlur = !!value
        else if (key === "overviewWheel") data.overviewWheel = !!value
        else if (key === "overviewVimKeys") data.overviewVimKeys = !!value
        else if (key === "overviewMonitors") { if (["focused","all"].indexOf(String(value)) >= 0) data.overviewMonitors = String(value) }
        else if (key === "theme") data.theme = value === "glass" ? "glass" : "monarch"
        else if (key === "clipboardHistory") data.clipboardHistory = !!value
        else if (key === "lowBatteryNotify") data.lowBatteryNotify = !!value
        else if (key === "lowBatterySaver") data.lowBatterySaver = !!value
        else if (key === "lowBatteryWarn") {
            data.lowBatteryWarn = Math.round(Util.clamp(value, 5, 50, 20))
            // Keep the critical level below the warning level.
            if (data.lowBatteryCritical >= data.lowBatteryWarn)
                data.lowBatteryCritical = Math.max(3, data.lowBatteryWarn - 1)
        }
        else if (key === "lowBatteryCritical")
            data.lowBatteryCritical = Math.round(Util.clamp(value, 3, Math.max(3, data.lowBatteryWarn - 1), 8))
        else if (key === "nightLightTemp") data.nightLightTemp = Math.round(Util.clamp(value, 2500, 6500, 4000))
        else if (key === "asciiWallpaper") data.asciiWallpaper = !!value
        else if (key === "wallpaperTransition") data.wallpaperTransition = String(value)
        else if (key === "pfp") data.pfp = Pfp.validPath(value)
        else {
            console.warn("monarch-shell: unknown setting:", key)
            return
        }
        save()
    }
    function save() {
        // Inside a transaction nothing reaches the disk until commit.
        if (!transacting) saveTimer.restart()
    }

    // Transactional editing for live previews (Monarch Studio). Changes apply
    // immediately through the adapter so every surface previews them, but are
    // only written once commitTransaction() runs; rollbackTransaction()
    // restores the values captured by beginTransaction().
    readonly property var transactionKeys: [
        "frameThickness", "frameRounding", "gap", "flare", "reduceMotion",
        "hideContour", "materialShapes", "shellTransparency", "accent", "theme",
        "darkMode", "matugenEnabled", "frameEnabled"
    ]
    property bool transacting: false
    property var transactionSnapshot: ({})

    function beginTransaction() {
        if (transacting) return
        var snap = {}
        for (var i = 0; i < transactionKeys.length; i++)
            snap[transactionKeys[i]] = data[transactionKeys[i]]
        transactionSnapshot = snap
        transacting = true
    }

    function commitTransaction() {
        if (!transacting) return
        transacting = false
        transactionSnapshot = ({})
        saveTimer.restart()
    }

    function rollbackTransaction() {
        if (!transacting) return
        for (var i = 0; i < transactionKeys.length; i++) {
            var k = transactionKeys[i]
            if (transactionSnapshot[k] !== undefined) data[k] = transactionSnapshot[k]
        }
        transacting = false
        transactionSnapshot = ({})
        // The file was never touched while transacting, so nothing to write.
    }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/settings.json")
        atomicWrites: true
        watchChanges: true
        printErrors: false
        onLoaded: {
            // Older files may predate a setting; the JsonAdapter already fills
            // missing keys with defaults, so just stamp the current schema.
            if (store.adapter.schemaVersion < 1) {
                store.adapter.schemaVersion = 1
                saveTimer.restart()
            }
        }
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
            property bool darkMode: true
            property bool frameEnabled: true
            property bool matugenEnabled: true
            property string popupCurve: "default"
            property real popupDuration: 380
            property real bounceStrength: 1.0
            property real bounceWobble: 0.5
            property real bounceSpeed: 1.0
            property string launcherRecents: "[]"
            property string overviewStyle: "spring"
            property real overviewDuration: 320
            property real overviewCardWidth: 300
            property string overviewDensity: "cozy"
            property string overviewPreviews: "static"
            property real overviewDim: 0.5
            property bool overviewBlur: false
            property bool overviewWheel: true
            property bool overviewVimKeys: false
            property string overviewMonitors: "focused"
            property bool clipboardHistory: true
            property bool lowBatteryNotify: true
            property bool lowBatterySaver: false
            property real lowBatteryWarn: 20
            property real lowBatteryCritical: 8
            property real nightLightTemp: 4000
            property string pfp: ""
            property bool asciiWallpaper: false
            property string wallpaperTransition: "circle"
            // Wallpapers picked while ASCII mode is on: {monitor: path} as JSON.
            property string asciiWallpapers: "{}"
        }
    }
    Timer { id: saveTimer; interval: 40; onTriggered: store.writeAdapter() }
}
