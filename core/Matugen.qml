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
    readonly property bool available: Settings.data.matugenEnabled && loaded && validPalette()
    readonly property bool dark: Settings.data.darkMode

    readonly property string cacheRoot: {
        var configured = Quickshell.env("XDG_CACHE_HOME")
        if (configured && configured !== "") return configured
        return (Quickshell.env("HOME") || "") + "/.cache"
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

    // Picks the dark or light variant, falling back when Matugen is off or
    // the template has not written that key.
    function pick(key, darkFallback, lightFallback) {
        var v = palette.adapter[dark ? key : key + "Light"]
        return available && validHex(v) ? v : (dark ? darkFallback : lightFallback)
    }

    readonly property color primary: pick("primary", "#9bb4ff", "#3f5aa9")
    readonly property color secondary: pick("secondary", "#6ee7d2", "#006b5d")
    readonly property color surface: pick("surface", "#0b0e17", "#f8f9ff")
    readonly property color surfaceContainer: pick("surfaceContainer", "#1d253b", "#eaedf7")
    readonly property color surfaceText: pick("surfaceText", "#f2f4fb", "#181c24")
    readonly property color variantText: pick("variantText", "#aab2c9", "#444a5a")
    readonly property color error: pick("error", "#ff7a90", "#ba1a1a")
    readonly property color outline: pick("outline", "#90909a", "#747884")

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
            property string primaryLight: ""
            property string secondaryLight: ""
            property string surfaceLight: ""
            property string surfaceContainerLight: ""
            property string surfaceTextLight: ""
            property string variantTextLight: ""
            property string errorLight: ""
            property string outlineLight: ""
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
