import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.theme
import qs.core
import qs.components
import qs.animations

// Contents of the notifications popup. The NotificationServer itself lives in
// shell.qml and is passed in so the daemon registration survives shell reloads.
Item {
    id: panel
    anchors.fill: parent
    property var server: null
    property bool reveal: false

    readonly property var items: panel.server ? panel.server.trackedNotifications.values : []

    function clearAll() {
        // Copy first: dismissing changes the live list while we walk it.
        var list = Array.from(panel.items)
        for (var i = 0; i < list.length; i++) list[i].dismiss()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        RowLayout {
            id: header
            property real riseY: 0
            transform: Translate { y: header.riseY }
            Layout.fillWidth: true
            Text {
                text: "Notifications"
                color: Theme.fg
                font { family: Theme.fontUi; pixelSize: Theme.sizeHeading }
            }
            Item { Layout.fillWidth: true }
            Text {
                visible: panel.items.length > 0
                text: panel.items.length
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
            }
            IconButton {
                visible: PopupConfig.blockOn("notifications", "clear") && panel.items.length > 0
                glyph: "\uf1f8"
                label: ""
                tint: Theme.muted
                onClicked: panel.clearAll()
            }
        }

        Rectangle {
            id: divider
            property real riseY: 0
            transform: Translate { y: divider.riseY }
            Layout.fillWidth: true
            height: 1
            color: Theme.borderSubtle
        }

        ListView {
            id: list
            property real riseY: 0
            transform: Translate { y: list.riseY }
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: PopupConfig.blockOn("notifications", "list") && panel.items.length > 0
            spacing: Theme.unit
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: panel.server ? panel.server.trackedNotifications : null

            delegate: Rectangle {
                id: card
                required property var modelData
                width: list.width
                // ListView sizes delegates by height, not implicitHeight.
                implicitHeight: Math.max(56, cardColumn.implicitHeight + Theme.unit * 2)
                height: implicitHeight
                radius: Theme.radiusS
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.9)
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    id: cardColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: Theme.unit
                    }
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: card.modelData.appName || "Notification"
                            textFormat: Text.PlainText
                            color: Theme.accent
                            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        IconButton {
                            glyph: "\uf00d"
                            label: ""
                            tint: Theme.muted
                            onClicked: card.modelData.dismiss()
                        }
                    }
                    Text {
                        text: card.modelData.summary || ""
                        textFormat: Text.PlainText
                        color: Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody; weight: Font.DemiBold }
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        visible: text !== ""
                    }
                    Text {
                        text: card.modelData.body || ""
                        textFormat: Text.PlainText
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 3
                        Layout.fillWidth: true
                        visible: text !== ""
                    }
                    Row {
                        Layout.fillWidth: true
                        spacing: Theme.unit
                        visible: card.modelData.actions && card.modelData.actions.length > 0
                        Repeater {
                            model: card.modelData.actions
                            delegate: Rectangle {
                                id: actionButton
                                required property var modelData
                                width: actionText.implicitWidth + Theme.unit * 2
                                height: 22
                                radius: Theme.radiusS
                                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                Text {
                                    id: actionText
                                    anchors.centerIn: parent
                                    text: actionButton.modelData.text
                                    textFormat: Text.PlainText
                                    color: Theme.accent
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: actionButton.modelData.invoke()
                                }
                            }
                        }
                    }
                }
            }
        }

        // Keeps the header at the top when the list is switched off.
        Item {
            Layout.fillHeight: true
            visible: !list.visible && panel.items.length > 0
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: panel.items.length === 0
            spacing: Theme.unit
            Item { Layout.fillHeight: true }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "\uf0f3"
                color: Theme.muted
                font { family: Theme.fontIcon; pixelSize: 28 }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "No notifications"
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
            Item { Layout.fillHeight: true }
        }
    }

    StaggeredReveal {
        trigger: panel.reveal
        targets: [header, divider, list]
    }
}
