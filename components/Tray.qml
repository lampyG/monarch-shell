import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.theme

// Status-notifier tray. SystemTrayItem.icon is already an image URL.
// Left click activates; right click (or menu-only items) opens the DBus menu.
Row {
    id: tray

    property var barWindow: null
    spacing: 2

    component TrayItem: Item {
        id: root

        required property var modelData
        property var barWindow: null

        width: 24
        height: 24

        readonly property string iconSource: modelData && modelData.icon ? modelData.icon : ""
        property bool iconFailed: false

        MaterialShape {
            anchors.fill: parent
            shape: mouse.containsMouse ? "cookie9" : "circle"
            color: mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
        }

        Image {
            id: icon
            anchors { fill: parent; margins: 2 }
            source: root.iconSource
            asynchronous: true
            mipmap: true
            fillMode: Image.PreserveAspectFit
            sourceSize { width: 32; height: 32 }
            smooth: true
            visible: root.iconSource !== "" && !root.iconFailed

            onSourceChanged: root.iconFailed = false
            onStatusChanged: {
                if (status === Image.Ready) root.iconFailed = false
                else if (status === Image.Error) root.iconFailed = true
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.iconSource === "" || root.iconFailed
            text: "\uf1c0"
            color: mouse.containsMouse ? Theme.fg : Theme.muted
            font { family: Theme.fontIcon; pixelSize: 14 }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onClicked: function(mouseEvent) {
                if (!root.modelData) return
                if (mouseEvent.button === Qt.RightButton || root.modelData.onlyMenu) {
                    // Scene coordinates of this icon; barWindow fills the screen.
                    var p = root.mapToItem(null, 0, 0)
                    menuAnchor.anchor.rect.x = p.x
                    menuAnchor.anchor.rect.y = p.y
                    menuAnchor.anchor.rect.width = root.width
                    menuAnchor.anchor.rect.height = root.height
                    menuAnchor.open()
                } else {
                    root.modelData.activate()
                }
            }
        }

        QsMenuAnchor {
            id: menuAnchor
            menu: root.modelData ? root.modelData.menu : null
            anchor.window: root.barWindow
        }
    }

    Repeater {
        model: SystemTray.items
        delegate: TrayItem {
            barWindow: tray.barWindow
        }
    }
}
