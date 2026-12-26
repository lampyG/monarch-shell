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

    readonly property color accent: available ? primary : fg
    readonly property color bg: available ? tint(surfaceBase, primary, 0.24) : Matugen.dark ? "#000000" : "#ffffff"
    readonly property color surface: available ? tint(containerBase, primary, 0.16) : Matugen.dark ? "#000000" : "#ffffff"
    readonly property color elevated: available ? Qt.lighter(surface, 1.18) : Matugen.dark ? "#141414" : "#f0f0f0"
    readonly property color fg: available ? textBase : Matugen.dark ? "#ffffff" : "#000000"
    readonly property color muted: available ? mutedBase : Matugen.dark ? "#b0b0b0" : "#505050"
    readonly property color danger: available ? errorBase : fg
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
