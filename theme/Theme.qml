pragma Singleton
import QtQuick
import Quickshell
import qs.core

// One design vocabulary for the whole shell. Change values here, not in modules.
Singleton {
    // Theme selection. Monarch uses Matugen when available; Glass uses the
    // translucent palette from the liquid-glass demo.
    readonly property bool glass: Settings.data.theme === "glass"
    readonly property real shellTransparency: Math.max(0, Math.min(1, Settings.data.shellTransparency || 0))
    readonly property real shellOpacity: 1.0 - shellTransparency
    // Material shapes everywhere; set false in settings for plain rounded rectangles.
    readonly property bool materialShapes: Settings.data.materialShapes

    readonly property bool dark: glass || Settings.data.darkMode   // Glass stays dark
    // Overlay colour that stays visible on both dark and light surfaces.
    function ink(a) { return dark ? Qt.rgba(1, 1, 1, a) : Qt.rgba(0, 0, 0, a) }

    // Small helper: lean a surface toward the accent without becoming it.
    function tint(base, accentColor, amount) {
        return Qt.rgba(
            base.r * (1 - amount) + accentColor.r * amount,
            base.g * (1 - amount) + accentColor.g * amount,
            base.b * (1 - amount) + accentColor.b * amount,
            base.a)
    }

    // Matugen on: wallpaper colours. Matugen off (or no palette): monochrome,
    // pitch black in dark mode and pure white in light mode.
    readonly property bool mono: !glass && !Matugen.available
    readonly property color bg: glass ? "#0b0b14" : mono ? (dark ? "#000000" : "#ffffff")
        : tint(Matugen.surface, Matugen.primary, dark ? 0.24 : 0.12)
    readonly property color surface: glass ? "#11111d" : mono ? (dark ? "#000000" : "#ffffff")
        : tint(Matugen.surfaceContainer, Matugen.primary, dark ? 0.16 : 0.08)
    readonly property color elevated: glass ? "#202033" : mono ? (dark ? "#141414" : "#f0f0f0")
        : dark ? Qt.lighter(surface, 1.15) : Qt.darker(surface, 1.06)
    readonly property color fg: glass ? "#f2f4fb" : mono ? (dark ? "#ffffff" : "#000000") : Matugen.surfaceText
    readonly property color muted: glass ? "#aab2c9" : mono ? (dark ? "#b0b0b0" : "#505050") : Matugen.variantText
    readonly property color accent: glass ? "#38bdf8" : mono ? fg : Matugen.primary
    readonly property color accentAlt: glass ? "#facc15" : mono ? muted : Matugen.secondary
    readonly property color danger: glass ? "#ff4d8d" : mono ? fg : Matugen.error
    readonly property color success: glass ? "#34d399" : mono ? fg : dark ? "#7ee0a2" : "#1b7a43"
    readonly property color warning: glass ? "#facc15" : mono ? muted : dark ? "#ffc86b" : "#8a5a00"
    readonly property color borderSubtle: glass ? Qt.rgba(1, 1, 1, 0.22)
        : mono ? ink(0.18)
        : Qt.rgba(Matugen.outline.r, Matugen.outline.g, Matugen.outline.b, 0.45)

    // A colour picked in widget settings: a palette name (follows the
    // wallpaper theme) or a fixed "#rrggbb".
    function paletteColor(name) {
        switch (name) {
        case "secondary": return accentAlt
        case "text": return fg
        case "muted": return muted
        case "surface": return elevated
        case "success": return success
        case "warning": return warning
        case "danger": return danger
        }
        return String(name).charAt(0) === "#" ? name : accent
    }

    // Fill colors are derived so alpha can be tuned in one place.
    // Transparency 0% is fully opaque; the glass theme keeps its own
    // translucent base and is scaled by the setting.
    readonly property real frameFillAlpha: (glass ? 0.55 : 1.0) * shellOpacity
    readonly property real bodyFillAlpha: (glass ? 0.86 : 1.0) * shellOpacity
    readonly property color frameFill: Qt.rgba(bg.r, bg.g, bg.b, frameFillAlpha)
    readonly property color bodyFill: Qt.rgba(surface.r, surface.g, surface.b, bodyFillAlpha)

    // Interaction feedback, shared by buttons, chips, tray and editor chrome.
    readonly property real hoverFillAlpha: 0.09
    readonly property real pressedFillAlpha: 0.14
    readonly property real selectedFillAlpha: 0.2
    readonly property real selectedBorderAlpha: 0.4
    readonly property real idleFillAlpha: 0.04
    readonly property color hoverFill: ink(hoverFillAlpha)
    readonly property color pressedFill: ink(pressedFillAlpha)
    readonly property color idleFill: ink(idleFillAlpha)
    readonly property color accentFill: Qt.rgba(accent.r, accent.g, accent.b, selectedFillAlpha)
    readonly property color accentBorder: Qt.rgba(accent.r, accent.g, accent.b, selectedBorderAlpha)

    // Keyboard focus indicator, shared by every focusable control.
    readonly property color focusRing: accent
    readonly property int focusRingWidth: 2

    // Frame / morph geometry (the configurable screen border).
    property real frameThickness: Settings.data.frameEnabled ? Settings.data.frameThickness : 0
    property real frameRounding: Settings.data.frameRounding
    property real gap: Settings.data.gap
    property real flare: Settings.data.flare
    // Short aliases matching the feature names.
    readonly property real thickness: frameThickness
    readonly property real rounding: frameRounding

    // Radii and rhythm.
    // Rounding and melt flare both at 0 means square popups everywhere.
    readonly property bool sharp: Settings.data.frameRounding === 0 && Settings.data.flare === 0
    readonly property int radiusS: sharp ? 0 : 8
    readonly property int radiusM: sharp ? 0 : 14
    readonly property int radiusL: sharp ? 0 : 22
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
    // Popup open/close curve (see Motion.curves) and the duration used by the
    // easing curves; springs ignore the duration.
    readonly property string popupCurve: Settings.data.popupCurve
    readonly property int popupDuration: Math.round(Settings.data.popupDuration)
}
