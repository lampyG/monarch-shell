pragma Singleton
import QtQuick
import Quickshell
import "WidgetSchema.js" as WidgetSchema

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
//   services: ["audio", ...]                            informational only
//   version                                             widget API version (1)
Singleton {
    id: registry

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
                    { value: "down", label: "Down" }, { value: "right", label: "Right" } ] }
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
