import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.core
import qs.services

// Clipboard history. Type to filter, Up/Down to choose, Enter (or a click)
// puts the entry back on the clipboard and closes Settings so you can paste.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true

    property int sel: 0
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var shown: {
        var all = ClipboardService.items
        if (page.query === "") return all
        return all.filter(function (e) { return e.text.toLowerCase().indexOf(page.query) >= 0 })
    }

    function pick(entry) {
        if (!entry) return
        ClipboardService.copy(entry.id)
        ShellState.hide("settings")
        ShellState.hide("quick")
    }

    onShownChanged: sel = Math.max(0, Math.min(sel, shown.length - 1))
    onQueryChanged: sel = 0

    onVisibleChanged: {
        if (!visible) return
        ClipboardService.refresh()
        Qt.callLater(search.focusInput)
    }
    Component.onCompleted: {
        if (!visible) return
        ClipboardService.refresh()
        Qt.callLater(search.focusInput)
    }
    Timer {
        interval: 2000
        repeat: true
        running: page.visible
        onTriggered: ClipboardService.refresh()
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        Text {
            visible: !ClipboardService.available
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Clipboard history needs cliphist and wl-clipboard. Install them (pacman -S cliphist wl-clipboard) and restart the shell."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }

        SettingsToggle {
            visible: ClipboardService.available
            Layout.fillWidth: true
            label: "Collect clipboard history"
            detail: "Copied passwords are stored too; delete entries or clear all below"
            checked: Settings.data.clipboardHistory
            onToggled: Settings.set("clipboardHistory", !Settings.data.clipboardHistory)
        }

        RowLayout {
            visible: ClipboardService.available
            Layout.fillWidth: true
            spacing: 6
            LineEdit {
                id: search
                Layout.fillWidth: true
                placeholder: "Search clipboard history"
                onAccepted: page.pick(page.shown[page.sel])
                Keys.onDownPressed: page.sel = Math.min(page.shown.length - 1, page.sel + 1)
                Keys.onUpPressed: page.sel = Math.max(0, page.sel - 1)
            }
            IconButton {
                glyph: "\uf1f8"
                label: "Clear all"
                tint: Theme.muted
                onClicked: ClipboardService.wipe()
            }
        }

        Text {
            visible: ClipboardService.available && page.shown.length === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: page.query !== "" ? "Nothing matches."
                : Settings.data.clipboardHistory ? "Nothing copied yet. New copies show up here."
                : "History is off. Turn it on above to start collecting."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Repeater {
            model: ClipboardService.available ? page.shown : []
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: index === page.sel
                Layout.fillWidth: true
                Layout.preferredHeight: 34

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS
                    color: row.current ? Theme.accentFill
                        : area.containsMouse ? Theme.hoverFill : "transparent"
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.pick(row.modelData)
                }
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 4 }
                    spacing: 8
                    Text {
                        text: row.modelData.image ? "\uf03e" : "\uf0f6"
                        color: row.current ? Theme.accent : Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: row.modelData.image ? "Image  ·  " + row.modelData.text : row.modelData.text
                        color: row.current ? Theme.accent : Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    IconButton {
                        glyph: "\uf00d"
                        accessibleName: "Delete entry"
                        tint: Theme.muted
                        onClicked: ClipboardService.remove(row.modelData.id)
                    }
                }
            }
        }

        Text {
            visible: ClipboardService.available
            Layout.fillWidth: true
            Layout.topMargin: Theme.unit
            wrapMode: Text.WordWrap
            text: "Picking an entry copies it and closes Settings; paste with Ctrl+V. Bind a key to open this page: qs -c monarch-shell ipc call monarch-clipboard show"
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
    }
}
