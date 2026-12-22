import QtQuick
import qs.theme

// Right-click menu for the Studio canvas. Fills its parent so one click
// anywhere outside the menu dismisses it. `entries` is a list of
//   { label, glyph, action, danger, enabled, separator }
// and the chosen entry's `action` string comes back through triggered().
Item {
    id: root
    property var entries: []
    property bool open: false
    property real menuX: 0
    property real menuY: 0

    signal triggered(string action)

    visible: open

    function openAt(x, y, list) {
        entries = list
        menuX = x
        menuY = y
        open = true
    }

    function close() { open = false }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
    }

    Rectangle {
        id: panel
        // Keep the whole menu on screen.
        x: Math.max(8, Math.min(root.menuX, root.width - width - 8))
        y: Math.max(8, Math.min(root.menuY, root.height - height - 8))
        width: 232
        height: column.implicitHeight + Theme.unit * 2
        radius: Theme.radiusM
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.98)
        border.width: 1
        border.color: Theme.accentBorder

        Column {
            id: column
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.unit }
            spacing: 0

            Repeater {
                model: root.entries
                delegate: Item {
                    id: row
                    required property var modelData
                    readonly property bool separator: modelData.separator === true
                    readonly property bool usable: modelData.enabled !== false
                    width: column.width
                    height: separator ? 9 : 32

                    Rectangle {
                        visible: row.separator
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 8; rightMargin: 8 }
                        height: 1
                        color: Theme.borderSubtle
                    }

                    Rectangle {
                        visible: !row.separator
                        anchors.fill: parent
                        radius: Theme.radiusS
                        color: hover.containsMouse && row.usable ? Theme.hoverFill : "transparent"
                    }
                    Text {
                        visible: !row.separator
                        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        width: 18
                        text: row.modelData.glyph || ""
                        color: row.modelData.danger ? Theme.danger : Theme.accent
                        font { family: Theme.fontIcon; pixelSize: 13 }
                    }
                    Text {
                        visible: !row.separator
                        anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: row.modelData.label || ""
                        elide: Text.ElideRight
                        color: row.modelData.danger ? Theme.danger : Theme.fg
                        opacity: row.usable ? 1 : 0.4
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    MouseArea {
                        id: hover
                        visible: !row.separator
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: row.usable
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var action = row.modelData.action
                            root.close()
                            root.triggered(action)
                        }
                    }
                }
            }
        }
    }
}
