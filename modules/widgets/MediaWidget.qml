import QtQuick
import Quickshell.Services.Mpris
import qs.theme

Item {
    id: widget
    property bool editMode: false

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property bool controllable: !widget.editMode && widget.player !== null

    Column {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Theme.unit

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: widget.player ? widget.player.trackTitle : "No media"
            color: Theme.fg
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            elide: Text.ElideRight
            width: parent.width - Theme.unit * 4
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: widget.player ? widget.player.trackArtist : "Nothing playing"
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            elide: Text.ElideRight
            width: parent.width - Theme.unit * 4
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.unit * 3

            Text {
                text: "\uf060"
                color: widget.controllable ? Theme.muted : Theme.borderSubtle
                font { family: Theme.fontIcon; pixelSize: 18 }
                MouseArea {
                    anchors.fill: parent
                    enabled: widget.controllable
                    onClicked: widget.player.previous()
                }
            }
            Text {
                text: widget.player && widget.player.isPlaying ? "\uf04c" : "\uf04b"
                color: widget.controllable ? Theme.accent : Theme.borderSubtle
                font { family: Theme.fontIcon; pixelSize: 20 }
                MouseArea {
                    anchors.fill: parent
                    enabled: widget.controllable
                    onClicked: widget.player.togglePlaying()
                }
            }
            Text {
                text: "\uf061"
                color: widget.controllable ? Theme.muted : Theme.borderSubtle
                font { family: Theme.fontIcon; pixelSize: 18 }
                MouseArea {
                    anchors.fill: parent
                    enabled: widget.controllable
                    onClicked: widget.player.next()
                }
            }
        }
    }
}
