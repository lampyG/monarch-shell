import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.theme
import qs.components
import qs.core
import qs.services

// The dashboard: quick status chips, a profile card with system history, and
// the media player. It has no popup logic of its own; it is shown either inside
// the top bar once the bar has grown into it, or inside its own body hanging
// from a stretched bar. `topInset` keeps it clear of the bar in the second case.
Item {
    id: dash
    property real topInset: 0
    property real bottomInset: 0

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Take keyboard focus when shown so Escape reaches us even if the
    // application-wide shortcut does not.
    onVisibleChanged: if (visible) forceActiveFocus()
    Keys.onEscapePressed: function(event) {
        OverlayManager.dismiss()
        event.accepted = true
    }

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string user: Quickshell.env("USER") || "user"
    readonly property string home: Quickshell.env("HOME") || ""

    function openPage(page) {
        ShellState.hide("dashboard")
        ShellState.showQuickPage(page)
    }

    component Card: Rectangle {
        radius: Theme.radiusM
        color: Theme.idleFill
        border { width: 1; color: Qt.rgba(1, 1, 1, 0.05) }
    }

    // Small round-ended status button; click jumps to the matching page.
    component Chip: Rectangle {
        id: chip
        property string glyph: ""
        property string text: ""
        property color tint: Theme.fg
        signal clicked()
        Layout.fillWidth: true
        Layout.preferredWidth: 0
        implicitHeight: 34
        radius: height / 2
        color: chipMouse.containsMouse ? Theme.hoverFill : Theme.idleFill

        RowLayout {
            anchors { fill: parent; leftMargin: Theme.unit * 3; rightMargin: Theme.unit * 3 }
            spacing: Theme.unit * 2
            Item { Layout.fillWidth: true }
            Text {
                text: chip.glyph
                color: chip.tint
                font { family: Theme.fontIcon; pixelSize: Theme.sizeBody + 1 }
            }
            Text {
                text: chip.text
                color: Theme.fg
                elide: Text.ElideRight
                Layout.maximumWidth: chip.width - Theme.unit * 14
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
            Item { Layout.fillWidth: true }
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    ColumnLayout {
        anchors { fill: parent; topMargin: dash.topInset; bottomMargin: dash.bottomInset }
        spacing: Theme.unit * 3

        // ---- status chips ----------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.unit * 2

            Chip {
                visible: SystemService.batteryAvailable
                glyph: SystemService.batteryGlyph
                text: SystemService.batteryPercent + "%"
                tint: SystemService.batteryPercent <= 15 && !SystemService.batteryCharging
                    ? Theme.danger : Theme.fg
                onClicked: dash.openPage("power")
            }
            Chip {
                visible: !SystemService.batteryAvailable
                glyph: "\uf11c"
                text: SystemService.kbCode
                tint: Theme.accent
                onClicked: SystemService.cycleLayout()
            }
            Chip {
                glyph: "\uf1eb"
                text: SystemService.wifiOn ? (SystemService.wifiSsid || "On") : "Off"
                tint: SystemService.wifiOn ? Theme.accent : Theme.muted
                onClicked: dash.openPage("wifi")
            }
            Chip {
                glyph: "\uf293"
                text: SystemService.bluetoothOn ? "On" : "Off"
                tint: SystemService.bluetoothOn ? Theme.accent : Theme.muted
                onClicked: dash.openPage("bluetooth")
            }
            Chip {
                glyph: SystemService.muted ? "\uf026" : "\uf028"
                text: SystemService.muted ? "Muted" : Math.round(SystemService.volume * 100) + "%"
                tint: SystemService.muted ? Theme.muted : Theme.accent
                onClicked: dash.openPage("sound")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.unit * 3

            // ---- left: profile, line, history ---------------------------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 0
                Layout.horizontalStretchFactor: 3
                spacing: Theme.unit * 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.unit * 3

                    Item {
                        Layout.preferredWidth: 58
                        Layout.preferredHeight: 58
                        Layout.alignment: Qt.AlignVCenter

                        // Fallback avatar until (or unless) ~/.face loads.
                        MaterialShape {
                            anchors.fill: parent
                            shape: "cookie9"
                            color: Theme.accentFill
                            visible: face.status !== Image.Ready
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: face.status !== Image.Ready
                            text: dash.user.charAt(0).toUpperCase()
                            color: Theme.accent
                            font { family: Theme.fontUi; pixelSize: Theme.sizeHeading + 4; weight: Font.DemiBold }
                        }
                        RoundedImage {
                            id: face
                            anchors.fill: parent
                            radius: width / 2
                            decodeWidth: 160
                            asynchronous: true
                            visible: status === Image.Ready
                            source: dash.home ? "file://" + dash.home + "/.face" : ""
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0
                        Text {
                            text: Qt.formatTime(clock.date, "HH:mm")
                            color: Theme.fg
                            font { family: Theme.fontMono; pixelSize: Theme.sizeDisplay }
                        }
                        Text {
                            text: Qt.formatDate(clock.date, "dddd, d MMMM")
                            color: Theme.fg
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                        }
                        Text {
                            text: dash.user + (StatsService.hostname ? "@" + StatsService.hostname : "")
                                + (StatsService.uptimeText ? "  ·  " + StatsService.uptimeText : "")
                            color: Theme.muted
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 3
                    radius: 1.5
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
                }

                Card {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors { fill: parent; margins: Theme.unit * 3 }
                        spacing: Theme.unit * 2

                        Row {
                            spacing: Theme.unit * 4
                            Repeater {
                                model: {
                                    var list = [
                                        { name: "CPU", value: Math.round(StatsService.cpuNow * 100) + "%", color: Theme.accent },
                                        { name: "RAM", value: Math.round(StatsService.memNow * 100) + "%", color: Theme.accentAlt }
                                    ]
                                    if (StatsService.hasTemp)
                                        list.push({ name: "Temp", value: Math.round(StatsService.tempC) + "°", color: Theme.warning })
                                    return list
                                }
                                delegate: Row {
                                    id: legend
                                    required property var modelData
                                    spacing: Theme.unit * 1.5
                                    Rectangle {
                                        width: 8; height: 8; radius: 4
                                        y: (legendText.height - height) / 2
                                        color: legend.modelData.color
                                    }
                                    Text {
                                        id: legendText
                                        text: legend.modelData.name + " " + legend.modelData.value
                                        color: Theme.muted
                                        font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                                    }
                                }
                            }
                        }

                        SparkChart {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            capacity: StatsService.capacity
                            series: {
                                var list = [
                                    { values: StatsService.cpu, color: Theme.accent },
                                    { values: StatsService.mem, color: Theme.accentAlt }
                                ]
                                if (StatsService.hasTemp)
                                    list.push({ values: StatsService.temp, color: Theme.warning })
                                return list
                            }
                        }
                    }
                }
            }

            // ---- right: media and volume --------------------------------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 0
                Layout.horizontalStretchFactor: 2
                spacing: Theme.unit * 3

                Card {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // The player only reports its position when asked.
                    Timer {
                        interval: 1000
                        repeat: true
                        running: dash.visible && dash.player !== null && dash.player.isPlaying
                        onTriggered: dash.player.positionChanged()
                    }

                    ColumnLayout {
                        anchors { fill: parent; margins: Theme.unit * 3 }
                        spacing: Theme.unit * 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.unit * 3

                            Item {
                                Layout.preferredWidth: 46
                                Layout.preferredHeight: 46
                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: Theme.accentFill
                                    visible: cover.status !== Image.Ready
                                    Text {
                                        anchors.centerIn: parent
                                        text: "\uf001"
                                        color: Theme.accent
                                        font { family: Theme.fontIcon; pixelSize: 16 }
                                    }
                                }
                                RoundedImage {
                                    id: cover
                                    anchors.fill: parent
                                    radius: width / 2
                                    decodeWidth: 160
                                    asynchronous: true
                                    visible: status === Image.Ready
                                    source: dash.player && dash.player.trackArtUrl ? dash.player.trackArtUrl : ""
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: dash.player ? (dash.player.trackTitle || "Unknown") : "No media"
                                    color: Theme.fg
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody + 1; weight: Font.DemiBold }
                                }
                                Text {
                                    text: dash.player ? dash.player.trackArtist : "Nothing playing"
                                    color: Theme.muted
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                                }
                            }
                        }

                        // Progress line; click to seek where the player allows it.
                        Item {
                            id: progress
                            Layout.fillWidth: true
                            implicitHeight: 14
                            readonly property real ratio: dash.player && dash.player.lengthSupported
                                && dash.player.length > 0
                                ? Math.max(0, Math.min(1, dash.player.position / dash.player.length)) : 0
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                height: 4
                                radius: 2
                                color: Qt.rgba(1, 1, 1, 0.12)
                            }
                            Rectangle {
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: parent.width * progress.ratio
                                height: 4
                                radius: 2
                                color: Theme.accent
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: dash.player !== null && dash.player.canSeek
                                    && dash.player.positionSupported && dash.player.lengthSupported
                                onClicked: function(mouse) {
                                    dash.player.position = dash.player.length * (mouse.x / width)
                                }
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: Theme.unit * 3
                            IconButton {
                                glyph: "\uf048"
                                tint: Theme.muted
                                accessibleName: "Previous track"
                                onClicked: if (dash.player) dash.player.previous()
                            }
                            IconButton {
                                glyph: dash.player && dash.player.isPlaying ? "\uf04c" : "\uf04b"
                                tint: Theme.accent
                                accessibleName: "Play or pause"
                                onClicked: if (dash.player) dash.player.togglePlaying()
                            }
                            IconButton {
                                glyph: "\uf051"
                                tint: Theme.muted
                                accessibleName: "Next track"
                                onClicked: if (dash.player) dash.player.next()
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    implicitHeight: 44

                    RowLayout {
                        anchors { fill: parent; leftMargin: Theme.unit * 2; rightMargin: Theme.unit * 2 }
                        spacing: Theme.unit
                        IconButton {
                            glyph: SystemService.muted ? "\uf026" : "\uf028"
                            tint: SystemService.muted ? Theme.muted : Theme.accent
                            accessibleName: "Mute"
                            onClicked: SystemService.toggleMute()
                        }
                        VolumeSlider {
                            Layout.fillWidth: true
                            value: SystemService.volume
                            onMoved: function(v) { SystemService.setVolume(v) }
                        }
                    }
                }
            }
        }
    }
}
