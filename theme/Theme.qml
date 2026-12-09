pragma Singleton
import QtQuick
import Quickshell
import qs.core

// One design vocabulary for the whole shell. Change values here, not in modules.
Singleton {
    // Palette — Matugen-derived when available; current palette as fallback.
    readonly property color bg: Matugen.surface
    readonly property color surface: Matugen.surfaceContainer
    readonly property color elevated: Matugen.available
        ? Qt.lighter(Matugen.surfaceContainer, 1.15) : "#27334f"
    readonly property color fg: Matugen.surfaceText
    readonly property color muted: Matugen.variantText
    readonly property color accent: Matugen.available ? Matugen.primary : Settings.data.accent
    readonly property color accentAlt: Matugen.secondary
    readonly property color danger: Matugen.error
    readonly property color success: "#7ee0a2"
    readonly property color warning: "#ffc86b"
    readonly property color borderSubtle: Matugen.available
        ? Qt.rgba(Matugen.outline.r, Matugen.outline.g, Matugen.outline.b, 0.45)
        : Qt.rgba(1, 1, 1, 0.09)

    // Fill colors are derived so alpha can be tuned in one place.
    readonly property real frameAlpha: 0.88
    readonly property real bodyAlpha: 0.97
    readonly property color frameFill: Qt.rgba(bg.r, bg.g, bg.b, frameAlpha)
    readonly property color bodyFill: Qt.rgba(surface.r, surface.g, surface.b, bodyAlpha)

    // Frame / morph geometry (the configurable screen border).
    property real frameThickness: Settings.data.frameThickness
    property real frameRounding: Settings.data.frameRounding
    property real gap: Settings.data.gap
    property real flare: Settings.data.flare
    // Short aliases matching the feature names.
    readonly property real thickness: frameThickness
    readonly property real rounding: frameRounding

    // Radii and rhythm.
    readonly property int radiusS: 8
    readonly property int radiusM: 14
    readonly property int radiusL: 22
    readonly property int unit: 4
    readonly property int barHeight: 44
    readonly property int screenMargin: 12

    // Type. JetBrainsMono Nerd Font covers icon glyphs used in this shell.
    readonly property string fontUi: "Adwaita Sans"
    readonly property string fontMono: "JetBrains Mono"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"
    readonly property int sizeSmall: 11
    readonly property int sizeBody: 13
    readonly property int sizeHeading: 17
    readonly property int sizeDisplay: 30

    // Motion.
    property bool reduceMotion: Settings.data.reduceMotion
    readonly property int durFast: 120
    readonly property int durNormal: 220
    readonly property int durSlow: 360
}
