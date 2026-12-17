import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.theme
import qs.components
import qs.animations

// A small, transient banner for incoming notifications. It lives on its own
// layer-shell window so it floats above the frame without touching the eight
// shader surfaces. Clicking it opens the full notification centre; the close
// button just dismisses the banner and leaves the notification tracked.
PanelWindow {
    id: toast
    required property var screenInfo

    screen: toast.screenInfo
    color: "transparent"
    focusable: false
    // Follow keyboard focus so the banner shows on the monitor the user is
    // actually looking at. Fall back to every monitor if Hyprland is absent.
    visible: appear.value > 0.01
        && (!Hyprland.focusedMonitor || Hyprland.focusedMonitor.name === toast.screenInfo.name)

    WlrLayershell.namespace: "monarch-shell-notification-toast"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1

    anchors { top: true; right: true }
    margins.top: Theme.frameThickness + Theme.unit * 3
    margins.right: Theme.screenMargin + Theme.unit
    implicitWidth: card.width
    implicitHeight: card.height

    Fade {
        id: appear
        target: ShellState.toastVisible && ShellState.toastNotification ? 1 : 0
        duration: Theme.durNormal
    }

    // Only the card itself takes input; the rest of the screen stays clickable.
    mask: Region { item: card }

    Rectangle {
        id: card
        width: 340
        height: Math.max(72, body.implicitHeight + Theme.unit * 4)
        radius: Theme.radiusM
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.97)
        border.width: 1
        border.color: Theme.borderSubtle
        opacity: appear.value
        transform: Translate { y: (1 - appear.value) * -16 }

        // Clicking the banner opens the full notification centre. Declared
        // first so the close button and text sit above it in input order.
        MouseArea {
            anchors.fill: parent
            onClicked: {
                ShellState.hideToast()
                ShellState.show("notifications")
            }
        }

        RowLayout {
            id: body
            anchors {
                fill: parent
                leftMargin: Theme.unit * 3
                rightMargin: Theme.unit * 2
                topMargin: Theme.unit * 2
                bottomMargin: Theme.unit * 2
            }
            spacing: Theme.unit * 2

            Text {
                Layout.alignment: Qt.AlignTop
                text: "\uf0f3"
                color: Theme.accent
                font { family: Theme.fontIcon; pixelSize: Theme.sizeHeading }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: (ShellState.toastNotification && ShellState.toastNotification.appName)
                          || "Notification"
                    color: Theme.accent
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: (ShellState.toastNotification && ShellState.toastNotification.summary) || ""
                    color: Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody; weight: Font.DemiBold }
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text !== ""
                }
                Text {
                    text: (ShellState.toastNotification && ShellState.toastNotification.body) || ""
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text !== ""
                }
            }

            IconButton {
                Layout.alignment: Qt.AlignTop
                glyph: "\uf00d"
                label: ""
                tint: Theme.muted
                onClicked: ShellState.hideToast()
            }
        }

        // Thin remaining-time indicator that drains as the timer runs out.
        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                margins: 1
            }
            height: 2
            radius: 1
            color: Theme.accent
            opacity: 0.6
            transform: Scale {
                origin.x: 0
                xScale: toastTime.value
            }
        }

        Fade {
            id: toastTime
            target: ShellState.toastVisible ? 0 : 1
            duration: ShellState.toastMs
        }
    }
}
