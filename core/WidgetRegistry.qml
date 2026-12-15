pragma Singleton
import QtQuick
import Quickshell

// Definitions only: stable widget types, their component, default geometry,
// and presentation metadata. Placed instances live in DesktopWidgetState.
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
            height: 120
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
            maxHeight: 8192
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
}
