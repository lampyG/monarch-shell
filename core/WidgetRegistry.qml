pragma Singleton
import QtQuick
import Quickshell
import "WidgetSchema.js" as WidgetSchema
import "ShapeGeometry.js" as ShapeGeometry

// Definitions only: stable widget types, their component, default geometry,
// and presentation metadata. Placed instances live in DesktopWidgetState.
//
// Widget API. To add a widget: create modules/widgets/<Name>.qml and add one
// entry below. Nothing else needs to change. An entry supports:
//   id, name, description, glyph, category, component   (required)
//   width, height                                       default size
//   minWidth/maxWidth/minHeight/maxHeight               resize limits
//   settings: [ { key, label, type, default, ... } ]    schema (WidgetSchema.js);
//       the editor builds its inspector controls from it and values are
//       validated on load/import. The widget reads them with
//       DesktopWidgetState.setting(instanceId, key, default).
//   bare                                                 no card behind the widget,
//       no content margins, and no shell background/spin/pulse controls
//   offscreen                                            may hang past the screen
//       edges and be larger than the screen
//   services: ["audio", ...]                            informational only
//   version                                             widget API version (1)
Singleton {
    id: registry

    readonly property var closedShapes: ShapeGeometry.keys(function(f) { return !f.open })
    readonly property var openShapes: ShapeGeometry.keys(function(f) { return f.open })
    readonly property var corneredShapes: ShapeGeometry.keys(function(f) { return f.corners })

    readonly property var definitions: [
        {
            id: "clock",
            name: "Clock",
            description: "Large time with the current date.",
            glyph: "\uf017",
            category: "Information",
            component: Qt.resolvedUrl("../modules/widgets/ClockWidget.qml"),
            width: 240,
            height: 120,
            version: 1,
            settings: [
                { key: "hour24", label: "24-hour time", type: "bool", default: true },
                { key: "showDate", label: "Show date", type: "bool", default: true }
            ]
        },
        {
            id: "anime-clock",
            name: "Anime Clock",
            description: "Animated anime characters display the current time.",
            glyph: "\uf1f8",
            category: "Information",
            component: Qt.resolvedUrl("../modules/widgets/AnimeClockWidget.qml"),
            width: 240,
            height: 120
        },
        {
            id: "date",
            name: "Date",
            description: "Weekday, day and month at a glance.",
            glyph: "\uf073",
            category: "Information",
            component: Qt.resolvedUrl("../modules/widgets/DateWidget.qml"),
            width: 220,
            height: 120
        },
        {
            id: "media",
            name: "Media",
            description: "Current MPRIS track and playback controls.",
            glyph: "\uf001",
            category: "Media",
            component: Qt.resolvedUrl("../modules/widgets/MediaWidget.qml"),
            width: 300,
            height: 120
        },
        {
            id: "custom-media",
            name: "Custom Media",
            description: "Your own image, GIF or video. Click Add media on the desktop.",
            glyph: "\uf03e",
            category: "Media",
            component: Qt.resolvedUrl("../modules/widgets/CustomMediaWidget.qml"),
            width: 320,
            height: 220,
            maxWidth: 8192,
            maxHeight: 8192,
            version: 1,
            settings: [
                { key: "path", label: "File path", type: "text", default: "", maxLength: 4096 },
                { key: "fit", label: "Fit", type: "choice", default: "crop", options: [
                    { value: "crop", label: "Fill (crop)" }, { value: "contain", label: "Whole picture" } ] }
            ]
        },
        {
            id: "audio-visualizer",
            name: "Audio Visualizer",
            description: "Live cava spectrum: Monstercat bars, one-sided wave or pulsing shape. Resize freely.",
            glyph: "\uf001",
            category: "Media",
            component: Qt.resolvedUrl("../modules/widgets/AudioVisualizerWidget.qml"),
            width: 320,
            height: 140,
            // Only the screen itself limits this widget's size.
            maxWidth: 8192,
            maxHeight: 8192,
            version: 1,
            services: ["cava"],
            settings: [
                { key: "mode", label: "Style", type: "choice", default: "bars", options: [
                    { value: "bars", label: "Bars" }, { value: "wave", label: "Wave" }, { value: "pulse", label: "Pulse" } ] },
                { key: "flip", label: "Wave direction", type: "choice", default: "up", options: [
                    { value: "up", label: "Up" }, { value: "left", label: "Left" },
                    { value: "down", label: "Down" }, { value: "right", label: "Right" } ] },
                { key: "barCount", label: "Bar count", type: "number", default: 32, min: 8, max: 128, step: 4 },
                { key: "sensitivity", label: "Sensitivity %", type: "number", default: 100, min: 25, max: 300, step: 5 },
                { key: "smoothing", label: "Smoothing %", type: "number", default: 50, min: 0, max: 95, step: 5 },
                { key: "gap", label: "Bar spacing %", type: "number", default: 35, min: 0, max: 80, step: 5 },
                { key: "barStyle", label: "Bar style", type: "choice", default: "rounded", options: [
                    { value: "rounded", label: "Rounded" }, { value: "flat", label: "Flat" }, { value: "blocks", label: "Blocks" } ] },
                { key: "anchor", label: "Bars grow from", type: "choice", default: "bottom", options: [
                    { value: "bottom", label: "Bottom" }, { value: "middle", label: "Middle" }, { value: "top", label: "Top" } ] },
                { key: "peaks", label: "Peak marks (bottom or top)", type: "bool", default: true }
            ]
        },
        {
            id: "shape",
            name: "Shape",
            description: "Basic and Material 3 shapes, filled or outlined, still or spinning.",
            glyph: "\uf219",
            category: "Decoration",
            component: Qt.resolvedUrl("../modules/widgets/ShapeWidget.qml"),
            width: 200,
            height: 200,
            // Small enough for dots and divider lines, limited only by the screen.
            minWidth: 48,
            minHeight: 24,
            maxWidth: 8192,
            maxHeight: 8192,
            bare: true,
            offscreen: true,
            version: 1,
            settings: [
                { key: "figure", label: "Shape", type: "shape", default: "cookie9", section: "SHAPE",
                    values: ShapeGeometry.keys() },
                { key: "rounding", label: "Corner rounding", type: "number", default: 0, min: 0, max: 100, step: 5,
                    suffix: "%", when: { figure: registry.corneredShapes } },
                { key: "starPoints", label: "Star points", type: "number", default: 5, min: 3, max: 16, step: 1,
                    when: { figure: "star" } },
                { key: "starDepth", label: "Inner radius", type: "number", default: 45, min: 10, max: 90, step: 5,
                    suffix: "%", when: { figure: "star" } },
                { key: "sweep", label: "Arc length", type: "number", default: 75, min: 5, max: 95, step: 5,
                    suffix: "%", when: { figure: "arc" } },

                { key: "filled", label: "Filled", type: "bool", default: true, section: "STYLE",
                    when: { figure: registry.closedShapes } },
                { key: "lineWidth", label: "Line width", type: "number", default: 10, min: 1, max: 64, step: 1,
                    suffix: "px", when: [{ filled: false }, { figure: registry.openShapes }] },
                { key: "dashed", label: "Dashed line", type: "bool", default: false,
                    when: [{ filled: false }, { figure: registry.openShapes }] },
                { key: "color", label: "Color", type: "color", default: "accent" },
                { key: "gradient", label: "Gradient", type: "bool", default: false,
                    when: { filled: true, figure: registry.closedShapes } },
                { key: "color2", label: "Second color", type: "color", default: "secondary",
                    when: { gradient: true, filled: true, figure: registry.closedShapes } },
                { key: "opacity", label: "Opacity", type: "number", default: 100, min: 5, max: 100, step: 5,
                    suffix: "%" },
                { key: "stretch", label: "Stretch to widget size", type: "bool", default: false },
                { key: "rotation", label: "Rotation", type: "number", default: 0, min: 0, max: 345, step: 15,
                    suffix: "°" },

                { key: "spin", label: "Spinning", type: "choice", default: "off", section: "MOTION", options: [
                    { value: "off", label: "Still" }, { value: "spin", label: "Spinning" },
                    { value: "beat", label: "Spin on beat" } ] },
                { key: "spinSpeed", label: "Spin speed", type: "number", default: 6, min: 1, max: 60, step: 1,
                    suffix: "rpm", when: { spin: "spin" } },
                { key: "direction", label: "Direction", type: "choice", default: "cw", when: { spin: ["spin", "beat"] },
                    options: [ { value: "cw", label: "Clockwise" }, { value: "ccw", label: "Counterclockwise" } ] },
                { key: "pulse", label: "Pulse on beat", type: "bool", default: false }
            ]
        },
        {
            id: "resource",
            name: "Resource",
            description: "Memory, CPU or GPU load.",
            glyph: "\uf0e4",
            category: "System",
            component: Qt.resolvedUrl("../modules/widgets/ResourceWidget.qml"),
            width: 140,
            height: 220,
            version: 1,
            settings: [
                { key: "metric", label: "Show", type: "choice", default: "mem", options: [
                    { value: "mem", label: "Memory" }, { value: "cpu", label: "CPU" }, { value: "gpu", label: "GPU" } ] },
                { key: "layout", label: "Layout", type: "choice", default: "auto", options: [
                    { value: "auto", label: "Auto" }, { value: "vertical", label: "Vertical" },
                    { value: "horizontal", label: "Horizontal" } ] }
            ]
        },
        {
            id: "system",
            name: "System",
            description: "Wi-Fi, volume and keyboard layout.",
            glyph: "\uf0c2",
            category: "System",
            component: Qt.resolvedUrl("../modules/widgets/SystemWidget.qml"),
            width: 280,
            height: 120
        }
    ]

    function definition(widgetId) {
        for (var i = 0; i < definitions.length; i++)
            if (definitions[i].id === widgetId) return definitions[i]
        return null
    }

    function component(widgetId) {
        var def = definition(widgetId)
        return def ? def.component : ""
    }

    function label(widgetId) {
        var def = definition(widgetId)
        return def ? def.name : widgetId
    }

    function bare(widgetId) {
        var def = definition(widgetId)
        return !!(def && def.bare)
    }

    function offscreen(widgetId) {
        var def = definition(widgetId)
        return !!(def && def.offscreen)
    }

    function schema(widgetId) {
        var def = definition(widgetId)
        return def && def.settings ? def.settings : []
    }

    // Validated copy of per-instance settings (schema fields coerced; shell-level
    // keys such as background and shape pass through).
    function coerceSettings(widgetId, settings) {
        return WidgetSchema.coerce(schema(widgetId), settings)
    }

    // Validate one value against the widget's schema field (unknown keys pass).
    function coerceValue(widgetId, key, value) {
        var f = WidgetSchema.field(schema(widgetId), key)
        return f ? WidgetSchema.coerceValue(f, value) : value
    }

    function settingDefault(widgetId, key) {
        var f = WidgetSchema.field(schema(widgetId), key)
        return f ? f.default : undefined
    }

    function categories() {
        var seen = {}, out = []
        for (var i = 0; i < definitions.length; i++) {
            var c = definitions[i].category || "Other"
            if (!seen[c]) { seen[c] = true; out.push(c) }
        }
        return out
    }
}
