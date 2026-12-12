import QtQuick
import qs.theme
import qs.services

Item {
    id: widget
    property bool editMode: false

    Column {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Theme.unit

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: SystemService.wifiOn
                ? (SystemService.wifiSsid || "Wi-Fi connected")
                : "Wi-Fi off"
            color: SystemService.wifiOn ? Theme.fg : Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            elide: Text.ElideRight
            width: parent.width - Theme.unit * 4
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: SystemService.muted ? "Muted" : Math.round(SystemService.volume * 100) + "% volume"
            color: Theme.muted
            font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Layout: " + (SystemService.kbLayout || SystemService.kbCode)
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
    }
}
