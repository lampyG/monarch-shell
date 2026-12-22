import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import "../../core/HyprConfig.js" as HC

// Config Studio: plain-text editing of the real Hyprland config files.
// Features: file list, line numbers, heuristic Lua lint, diff preview,
// backup-on-save, external-change detection, restore from backup, reload.
// Not implemented (see KNOWN_ISSUES): syntax highlighting, autocomplete,
// formatting, search/replace.
ColumnLayout {
    id: page
    spacing: Theme.unit
    property bool showDiff: false
    readonly property bool dirty: editor.text !== HyprConfigService.text
    readonly property var issues: HC.lintLua(editor.text)
    Component.onCompleted: HyprConfigService.refreshFiles()

    Connections {
        target: HyprConfigService
        function onTextChanged() { editor.text = HyprConfigService.text; page.showDiff = false }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: HyprConfigService.files
            delegate: IconButton {
                required property string modelData
                glyph: "\uf15b"
                label: modelData.split("/").pop()
                tint: Theme.fg
                selected: modelData === HyprConfigService.current
                onClicked: HyprConfigService.open(modelData)
            }
        }
    }
    Text {
        visible: HyprConfigService.files.length === 0
        text: "No .lua or .conf files found in " + HyprConfigService.dir
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: HyprConfigService.current !== ""
        radius: Theme.radiusS
        color: Qt.rgba(0, 0, 0, 0.25)
        border { width: 1; color: Theme.borderSubtle }
        clip: true

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 6
            visible: !page.showDiff
            contentWidth: editor.contentWidth + gutter.width + 12
            contentHeight: Math.max(height, editor.contentHeight)
            clip: true
            flickableDirection: Flickable.HorizontalAndVerticalFlick
            Text {
                id: gutter
                width: 34
                horizontalAlignment: Text.AlignRight
                color: Theme.muted
                font: editor.font
                text: { var s = ""; for (var i = 1; i <= editor.lineCount; i++) s += i + "\n"; return s }
            }
            TextEdit {
                id: editor
                x: gutter.width + 10
                width: Math.max(implicitWidth, flick.width - gutter.width - 16)
                color: Theme.fg
                selectionColor: Theme.accent
                font { family: Theme.fontMono; pixelSize: 12 }
                wrapMode: TextEdit.NoWrap
                selectByMouse: true
                // Tab inserts spaces instead of moving focus.
                Keys.onTabPressed: insert(cursorPosition, "    ")
            }
        }
        ListView {
            anchors.fill: parent
            anchors.margins: 6
            visible: page.showDiff
            clip: true
            model: HC.diff(HyprConfigService.text, editor.text)
            delegate: Text {
                required property var modelData
                width: ListView.view.width
                text: modelData.t + " " + modelData.s
                color: modelData.t === "+" ? "#7ee0a2" : modelData.t === "-" ? "#ff6b7a" : Theme.muted
                font { family: Theme.fontMono; pixelSize: 11 }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: page.issues.length > 0
        text: "Lint (heuristic, not a Lua parser): line " + page.issues[0].line + " " + page.issues[0].message
            + (page.issues.length > 1 ? " (+" + (page.issues.length - 1) + " more)" : "")
        color: Theme.accent
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
    }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: HyprConfigService.message !== ""
        text: HyprConfigService.message
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        visible: HyprConfigService.current !== ""
        IconButton { glyph: "\uf0c7"; label: "Save"; tint: Theme.fg; enabled: page.dirty
            onClicked: HyprConfigService.save(editor.text, false) }
        IconButton { visible: HyprConfigService.conflict; glyph: "\uf071"; label: "Save anyway"; tint: Theme.accent
            onClicked: HyprConfigService.save(editor.text, true) }
        IconButton { glyph: "\uf0e2"; label: "Discard"; tint: Theme.fg; enabled: page.dirty
            onClicked: editor.text = HyprConfigService.text }
        IconButton { glyph: "\uf0ec"; label: page.showDiff ? "Edit" : "Diff"; tint: Theme.fg; selected: page.showDiff
            onClicked: page.showDiff = !page.showDiff }
        IconButton { glyph: "\uf021"; label: "Reload Hyprland"; tint: Theme.fg
            onClicked: HyprConfigService.reloadHyprland() }
        IconButton { glyph: "\uf01e"; label: "Reload file"; tint: Theme.fg
            onClicked: HyprConfigService.open(HyprConfigService.current) }
        IconButton { glyph: "\uf0e2"; label: "Restore latest backup"; tint: Theme.fg
            visible: HyprConfigService.backups.length > 0
            onClicked: HyprConfigService.restore(HyprConfigService.backups[0]) }
    }
}
