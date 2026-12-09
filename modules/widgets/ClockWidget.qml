import QtQuick
import Quickshell
import qs.theme

Item {
    id: widget
    property bool editMode: false

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Column {
        anchors.centerIn: parent
        spacing: Theme.unit

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.fg
            font { family: Theme.fontMono; pixelSize: 40 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd, d MMMM")
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }
    }
}
