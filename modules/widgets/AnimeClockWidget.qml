import QtQuick
import Quickshell
import qs.theme

// Animated anime-digit clock. Each digit is an independently looping GIF.
Item {
    id: widget

    property bool editMode: false
    property bool use24Hour: true
    property int digitWidth: 45
    property int digitHeight: 100
    property int digitSpacing: 2

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property string displayTime: Qt.formatTime(
        clock.date,
        widget.use24Hour ? "HH:mm" : "hh:mm"
    )

    implicitWidth: digitWidth * 4 + 14 + digitSpacing * 4
    implicitHeight: digitHeight

    Row {
        anchors.centerIn: parent
        spacing: widget.digitSpacing

        Repeater {
            model: widget.displayTime.length

            delegate: Item {
                required property int index
                width: index === 2 ? 14 : widget.digitWidth
                height: widget.digitHeight

                AnimatedImage {
                    anchors.fill: parent
                    visible: parent.index !== 2
                    source: visible
                        ? Qt.resolvedUrl("aniclock/" + widget.displayTime.charAt(parent.index) + ".gif")
                        : ""
                    fillMode: Image.PreserveAspectFit
                    playing: true
                    paused: false
                    cache: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: parent.index === 2
                    text: ":"
                    color: Theme.fg
                    font {
                        family: Theme.fontMono
                        pixelSize: 30
                        weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
