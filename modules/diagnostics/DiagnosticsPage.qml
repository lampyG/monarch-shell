import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Read-only health overview. Checks run when the page opens or on request.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true
    onVisibleChanged: if (visible) DiagnosticsService.run()

    component Head: Text {
        Layout.topMargin: Theme.unit * 2
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
    }
    component Line: Text {
        property bool bad: false
        Layout.fillWidth: true
        wrapMode: Text.WrapAnywhere
        color: bad ? Theme.accent : Theme.fg
        font { family: Theme.fontMono; pixelSize: 11 }
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: 2

        RowLayout {
            spacing: 6
            IconButton { glyph: "\uf021"; label: DiagnosticsService.running ? "Checking..." : "Run checks"; tint: Theme.fg
                onClicked: DiagnosticsService.run() }
            IconButton { glyph: "\uf0c5"; label: "Copy report"; tint: Theme.fg
                onClicked: DiagnosticsService.copyReport() }
        }

        Head { text: "VERSIONS" }
        Line { text: "Quickshell  " + (DiagnosticsService.probe.versions.quickshell || "...") }
        Line { text: "Qt          " + (DiagnosticsService.qtVersion || "unknown") }
        Line { text: "Hyprland    " + (DiagnosticsService.probe.versions.hyprland || "...") }

        Head { text: "MONITORS" }
        Repeater {
            model: DiagnosticsService.screenInfo
            delegate: Line { required property var modelData
                text: modelData.name + "  " + modelData.width + "x" + modelData.height + "  @" + modelData.scale + "x" }
        }

        Head { text: "SERVICES" }
        Repeater {
            model: DiagnosticsService.services
            delegate: Line { required property var modelData
                bad: !modelData.ok
                text: (modelData.ok ? "ok       " : "PROBLEM  ") + modelData.name + (modelData.detail ? "  - " + modelData.detail : "") }
        }

        Head { text: "ACCESSIBILITY (CONTRAST)" }
        Repeater {
            model: DiagnosticsService.contrast
            delegate: Line { required property var modelData
                bad: !modelData.ok
                text: (modelData.ok ? "ok       " : "LOW      ") + modelData.name + "  " + modelData.ratio + ":1  (needs " + modelData.min + ")" }
        }

        Head { text: "SHADERS" }
        Line { text: DiagnosticsService.probe.shaders.length + " baked"; bad: false }
        Repeater {
            model: DiagnosticsService.probe.missingShaders
            delegate: Line { required property string modelData; bad: true
                text: modelData + " has no .qsb (run build-shaders.sh)" }
        }

        Head { text: "OPTIONAL TOOLS" }
        Line { visible: DiagnosticsService.ran && DiagnosticsService.missing.length === 0; text: "none missing" }
        Repeater {
            model: DiagnosticsService.missing
            delegate: Line { required property var modelData; bad: true
                text: modelData.cmd + "  - " + modelData.feature }
        }

        Head { text: "HYPRLAND CONFIG ERRORS" }
        Line { visible: DiagnosticsService.probe.configErrors.length === 0; text: "none" }
        Repeater {
            model: DiagnosticsService.probe.configErrors
            delegate: Line { required property string modelData; bad: true; text: modelData }
        }
    }
}
