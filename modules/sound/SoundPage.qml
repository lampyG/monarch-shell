import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Sound: output and microphone volume, mute and device choice.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        // ---- output ----------------------------------------------------------
        Text {
            text: "OUTPUT"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.unit * 2
            IconButton {
                glyph: SystemService.muted ? "\uf026" : "\uf028"
                accessibleName: SystemService.muted ? "Unmute output" : "Mute output"
                tint: SystemService.muted ? Theme.muted : Theme.fg
                onClicked: SystemService.toggleMute()
            }
            VolumeSlider {
                Layout.fillWidth: true
                value: SystemService.muted ? 0 : SystemService.volume
                onMoved: function(v) { SystemService.setVolume(v) }
            }
            Text {
                text: Math.round(SystemService.volume * 100) + "%"
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }

        Text {
            visible: SoundService.sinks.length === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "No output devices found. Check that PipeWire is running."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        Repeater {
            model: SoundService.sinks
            delegate: Item {
                id: sinkRow
                required property var modelData
                readonly property bool current: SoundService.isDefaultSink(modelData)
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS
                    color: sinkRow.current ? Theme.accentFill
                        : sinkArea.containsMouse ? Theme.hoverFill : "transparent"
                }
                Text {
                    anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: SoundService.label(sinkRow.modelData)
                    color: sinkRow.current ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                MouseArea {
                    id: sinkArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SoundService.setSink(sinkRow.modelData)
                }
            }
        }

        // ---- microphone ------------------------------------------------------
        Text {
            Layout.topMargin: Theme.unit * 2
            text: "MICROPHONE"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }
        RowLayout {
            visible: !!SoundService.source
            Layout.fillWidth: true
            spacing: Theme.unit * 2
            IconButton {
                glyph: SoundService.micMuted ? "\uf131" : "\uf130"
                accessibleName: SoundService.micMuted ? "Unmute microphone" : "Mute microphone"
                tint: SoundService.micMuted ? Theme.danger : Theme.fg
                onClicked: SoundService.toggleMicMute()
            }
            VolumeSlider {
                Layout.fillWidth: true
                value: SoundService.micMuted ? 0 : SoundService.micVolume
                onMoved: function(v) { SoundService.setMicVolume(v) }
            }
            Text {
                text: Math.round(SoundService.micVolume * 100) + "%"
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }
        Text {
            visible: SoundService.sources.length === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "No microphone found."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        Repeater {
            model: SoundService.sources
            delegate: Item {
                id: srcRow
                required property var modelData
                readonly property bool current: SoundService.isDefaultSource(modelData)
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS
                    color: srcRow.current ? Theme.accentFill
                        : srcArea.containsMouse ? Theme.hoverFill : "transparent"
                }
                Text {
                    anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: SoundService.label(srcRow.modelData)
                    color: srcRow.current ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                MouseArea {
                    id: srcArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SoundService.setSource(srcRow.modelData)
                }
            }
        }
    }
}
