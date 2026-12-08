pragma Singleton
import QtQuick
import Quickshell

// One design vocabulary for the whole shell. Change values here, not in modules.
Singleton {
    // Palette — deep ink surfaces, cool iris accent.
    readonly property color bg: "#0b0e17"
    readonly property color surface: "#151b2c"
    readonly property color elevated: "#1d253b"
    readonly property color fg: "#e8eaf2"
    readonly property color muted: "#9299b4"
    readonly property color accent: "#9bb4ff"
    readonly property color accentAlt: "#6ee7d2"
    readonly property color danger: "#ff7a90"
    readonly property color success: "#7ee0a2"
    readonly property color warning: "#ffc86b"
    readonly property color borderSubtle: Qt.rgba(1, 1, 1, 0.09)

    // Fill colors are derived so alpha can be tuned in one place.
    readonly property real frameAlpha: 0.55
    readonly property real bodyAlpha: 0.88
    readonly property color frameFill: Qt.rgba(bg.r, bg.g, bg.b, frameAlpha)
    readonly property color bodyFill: Qt.rgba(surface.r, surface.g, surface.b, bodyAlpha)

    // Frame / morph geometry (the configurable screen border).
    property real frameThickness: 10
    property real frameRounding: 32
    property real gap: 38
    property real flare: 46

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
    property bool reduceMotion: false
    readonly property int durFast: 120
    readonly property int durNormal: 220
    readonly property int durSlow: 360
}
