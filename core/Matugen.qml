pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Matugen compatibility. Matugen writes this shared file from the quickshell
// template in ~/.config/matugen/config.toml. The shell watches it and updates
// the palette whenever the wallpaper theme changes.
Singleton {
    id: matugen

    property bool loaded: false
    readonly property bool available: loaded && validPalette()

    readonly property string cacheRoot: {
        var configured = Quickshell.env("XDG_CACHE_HOME")
        if (configured && configured !== "") return configured
        var home = Quickshell.env("HOME")
        return (home && home !== "" ? home : "/home/loker") + "/.cache"
    }
    readonly property string colorsPath: cacheRoot + "/quickshell/matugen-colors.json"

    function validHex(value) {
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value)
    }

    function validPalette() {
        var p = palette.adapter
        return validHex(p.primary) && validHex(p.surface)
            && validHex(p.surfaceContainer) && validHex(p.surfaceText)
    }

    readonly property color primary: available && validHex(palette.adapter.primary)
        ? palette.adapter.primary : "#9bb4ff"
    readonly property color secondary: available && validHex(palette.adapter.secondary)
        ? palette.adapter.secondary : "#6ee7d2"
    readonly property color surface: available && validHex(palette.adapter.surface)
        ? palette.adapter.surface : "#0b0e17"
    readonly property color surfaceContainer: available && validHex(palette.adapter.surfaceContainer)
        ? palette.adapter.surfaceContainer : "#1d253b"
    readonly property color surfaceText: available && validHex(palette.adapter.surfaceText)
        ? palette.adapter.surfaceText : "#f2f4fb"
    readonly property color variantText: available && validHex(palette.adapter.variantText)
        ? palette.adapter.variantText : "#aab2c9"
    readonly property color error: available && validHex(palette.adapter.error)
        ? palette.adapter.error : "#ff7a90"
    readonly property color outline: available && validHex(palette.adapter.outline)
        ? palette.adapter.outline : "#90909a"

    FileView {
        id: palette
        path: matugen.colorsPath
        watchChanges: true
        printErrors: false

        adapter: JsonAdapter {
            property string primary: "#9bb4ff"
            property string secondary: "#6ee7d2"
            property string surface: "#0b0e17"
            property string surfaceContainer: "#1d253b"
            property string surfaceText: "#f2f4fb"
            property string variantText: "#aab2c9"
            property string error: "#ff7a90"
            property string outline: "#90909a"
        }

        onLoaded: matugen.loaded = true
        onFileChanged: reload()
        onLoadFailed: function(error) {
            matugen.loaded = false
            if (error !== FileViewError.FileNotFound)
                console.warn("monarch-shell: matugen palette failed to load:", error)
        }
    }
}
