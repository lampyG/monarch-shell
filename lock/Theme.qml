pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Standalone theme for monarch-ls. The palette now comes from the shared
// Matugen singleton instead of a second FileView reading the same file.
Singleton {
    id: theme

    readonly property bool available: Matugen.available

    // Lean a surface toward the accent without becoming the accent.
    function tint(base, accentColor, amount) {
        return Qt.rgba(
            base.r * (1 - amount) + accentColor.r * amount,
            base.g * (1 - amount) + accentColor.g * amount,
            base.b * (1 - amount) + accentColor.b * amount,
            base.a)
    }

    readonly property color primary: Matugen.primary
    readonly property color secondary: Matugen.secondary
    readonly property color surfaceBase: Matugen.surface
    readonly property color containerBase: Matugen.surfaceContainer
    readonly property color textBase: Matugen.surfaceText
    readonly property color mutedBase: Matugen.variantText
    readonly property color errorBase: Matugen.error
    readonly property color outlineBase: Matugen.outline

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
}
