import QtQuick
import Quickshell
import qs.core
import qs.theme

Item {
    id: widget
    property bool editMode: false
    // Set by DesktopWidgetWindow; settings come from the schema in WidgetRegistry.
    property string instanceId: ""
    readonly property bool hour24: DesktopWidgetState.setting(instanceId, "hour24", true) !== false
    readonly property bool showDate: DesktopWidgetState.setting(instanceId, "showDate", true) !== false

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Column {
        anchors.centerIn: parent
        spacing: Theme.unit

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, widget.hour24 ? "HH:mm" : "h:mm AP")
            color: Theme.fg
            font { family: Theme.fontMono; pixelSize: 40 }
        }
        Text {
            visible: widget.showDate
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd, d MMMM")
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }
    }
}
