import QtQuick
import qs.theme
import qs.components

// Shared chrome for Monarch Studio panels (library, inspector, ...): one
// surface, border, title row and close button so every panel looks alike.
Item {
    id: root
    property string title: ""
    property bool closable: false
    default property alias content: body.data
    signal closeRequested()

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusM
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.97)
        border.width: 1
        border.color: Theme.accentBorder
    }

    Item {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.unit * 3 }
        height: 30
        Text {
            anchors { left: parent.left; right: closeButton.left; verticalCenter: parent.verticalCenter }
            text: root.title.toUpperCase()
            color: Theme.accent
            elide: Text.ElideRight
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        EditButton {
            id: closeButton
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: root.closable
            glyph: "\uf00d"
            label: ""
            onClicked: root.closeRequested()
        }
    }

    Item {
        id: body
        anchors {
            top: header.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.unit * 3
            topMargin: Theme.unit
        }
    }
}
