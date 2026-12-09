import QtQuick
import Quickshell
import qs.theme

Item {
    id: widget
    property bool editMode: false

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Column {
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd")
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "d")
            color: Theme.fg
            font { family: Theme.fontMono; pixelSize: 44 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "MMMM yyyy")
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
    }
}
