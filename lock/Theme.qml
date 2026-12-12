pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Standalone theme for monarch-ls. Reads the same Matugen palette as
// monarch-shell, with hardcoded fallbacks when Matugen isn't available.
Singleton {
    id: theme

    property bool loaded: false
    readonly property bool available: loaded && validPalette()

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
        var p = store.adapter
        return validHex(p.primary) && validHex(p.surface)
            && validHex(p.surfaceContainer) && validHex(p.surfaceText)
    }

    // Lean a surface toward the accent without becoming the accent.
    function tint(base, accentColor, amount) {
        return Qt.rgba(
            base.r * (1 - amount) + accentColor.r * amount,
            base.g * (1 - amount) + accentColor.g * amount,
            base.b * (1 - amount) + accentColor.b * amount,
            base.a)
    }

    readonly property color primary: available && validHex(store.adapter.primary)
        ? store.adapter.primary : "#9bb4ff"
    readonly property color secondary: available && validHex(store.adapter.secondary)
        ? store.adapter.secondary : "#6ee7d2"
    readonly property color surfaceBase: available && validHex(store.adapter.surface)
        ? store.adapter.surface : "#0b0e17"
    readonly property color containerBase: available && validHex(store.adapter.surfaceContainer)
        ? store.adapter.surfaceContainer : "#1d253b"
    readonly property color textBase: available && validHex(store.adapter.surfaceText)
        ? store.adapter.surfaceText : "#f2f4fb"
    readonly property color mutedBase: available && validHex(store.adapter.variantText)
        ? store.adapter.variantText : "#aab2c9"
    readonly property color errorBase: available && validHex(store.adapter.error)
        ? store.adapter.error : "#ff7a90"
    readonly property color outlineBase: available && validHex(store.adapter.outline)
        ? store.adapter.outline : "#90909a"

    readonly property color accent: primary
    readonly property color bg: tint(surfaceBase, primary, 0.24)
    readonly property color surface: tint(containerBase, primary, 0.16)
    readonly property color elevated: Qt.lighter(surface, 1.18)
    readonly property color fg: textBase
    readonly property color muted: mutedBase
    readonly property color danger: errorBase
    readonly property color borderSubtle: Qt.rgba(
        outlineBase.r, outlineBase.g, outlineBase.b, 0.55)

    readonly property int unit: 4
    readonly property int radiusS: 8
    readonly property int radiusM: 18
    readonly property int duration: 260

    readonly property string fontUi: "Adwaita Sans"
    readonly property string fontMono: "JetBrains Mono"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"
    readonly property int sizeSmall: 11
    readonly property int sizeBody: 13

    FileView {
        id: store
        path: theme.colorsPath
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

        onLoaded: theme.loaded = true
        onFileChanged: reload()
        onLoadFailed: function(error) {
            theme.loaded = false
            if (error !== FileViewError.FileNotFound)
                console.warn("monarch-ls: Matugen palette failed to load:", error)
        }
    }
}
