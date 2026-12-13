import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// Labelled slider: the shared VolumeSlider handle maps 0..1 onto any range.
Item {
    id: root
    property string label: ""
    property real value: 0
    property real from: 0
    property real to: 1
    property string suffix: ""
    property bool percent: false
    signal moved(real value)

    implicitHeight: 48

    readonly property real span: Math.max(1, root.to - root.from)
    readonly property string display: root.percent
        ? Math.round(root.value * 100) + "%"
        : Math.round(root.value) + " " + root.suffix

    ColumnLayout {
        anchors.fill: parent
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: root.label
                color: Theme.fg
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: root.display
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
            }
        }

        VolumeSlider {
            Layout.fillWidth: true
            value: (root.value - root.from) / root.span
            onMoved: function(v) { root.moved(root.from + v * root.span) }
        }
    }
}
