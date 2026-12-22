import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Pam
import qs.lock
import qs.components
import qs.services

// One full-screen lock surface: blurred desktop, a right strip with the login
// box, and a top strip with clock, date, language and power controls.
Item {
    id: root

    property string shot: ""
    signal unlocked()

    readonly property string user: Quickshell.env("USER") || "user"
    readonly property string avatarPath: ProfileState.avatarSource

    // Layout knobs
    readonly property int gap: 14
    readonly property int loginWidth: Math.max(320, Math.min(400, width * 0.24))
    readonly property int topHeight: 88

    // Animation progress: 0 = hidden, 1 = in place
    property real veil: 0
    property real loginIn: 0
    property real topIn: 0

    property bool unlocking: false
    property bool checking: false
    property bool showFailure: false
    property string failureText: ""

    component Strip: Rectangle {
        radius: Theme.radiusM
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.82)
        border.width: 1
        border.color: Theme.borderSubtle
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Wait a moment so the surface is on screen before the strips move.
    Timer {
        interval: 90
        running: true
        onTriggered: intro.start()
    }

    Component.onCompleted: Qt.callLater(function() { input.forceActiveFocus() })

    ParallelAnimation {
        id: intro
        NumberAnimation {
            target: root; property: "veil"; to: 1
            duration: 500; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root; property: "loginIn"; to: 1
            duration: 620; easing.type: Easing.OutQuint
        }
        SequentialAnimation {
            PauseAnimation { duration: 220 }
            NumberAnimation {
                target: root; property: "topIn"; to: 1
                duration: 620; easing.type: Easing.OutQuint
            }
        }
    }

    // Reverse order: the top strip leaves first, then the login one.
    ParallelAnimation {
        id: outro
        NumberAnimation {
            target: root; property: "topIn"; to: 0
            duration: 300; easing.type: Easing.InCubic
        }
        SequentialAnimation {
            PauseAnimation { duration: 90 }
            NumberAnimation {
                target: root; property: "loginIn"; to: 0
                duration: 330; easing.type: Easing.InCubic
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 170 }
            NumberAnimation {
                target: root; property: "veil"; to: 0
                duration: 250; easing.type: Easing.InOutQuad
            }
        }
    }

    Timer {
        id: unlockTimer
        interval: 450
        onTriggered: root.unlocked()
    }

    // Blurred screenshot of the desktop
    Image {
        id: desktop
        anchors.fill: parent
        source: root.shot
        cache: false
        asynchronous: false
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: desktop
        visible: desktop.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blurMultiplier: 1.5
        blur: root.veil
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.35 * root.veil)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: input.forceActiveFocus()
    }

    // ---------- Top strip: clock, date, language, power ----------
    // The clipping area ends where the login strip starts, so the top strip
    // looks like it slides out from behind it.
    Item {
        width: root.width - root.loginWidth - root.gap
        height: root.topHeight + 2 * root.gap
        clip: true

        Strip {
            x: root.gap + (1 - root.topIn) * parent.width
            y: root.gap
            width: parent.width - 2 * root.gap
            height: root.topHeight

            Row {
                anchors {
                    left: parent.left
                    leftMargin: 28
                    verticalCenter: parent.verticalCenter
                }
                spacing: 22

                Text {
                    id: time
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: Theme.fg
                    font { family: Theme.fontMono; pixelSize: 46; weight: Font.Medium }
                }

                Text {
                    anchors.verticalCenter: time.verticalCenter
                    text: Qt.formatDate(clock.date, "dddd, d MMMM")
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: 17 }
                }
            }

            Row {
                anchors {
                    right: parent.right
                    rightMargin: 20
                    verticalCenter: parent.verticalCenter
                }
                spacing: 8

                LangWidget {}

                Item { width: 12; height: 1 }

                PowerButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "\uf08b"
                    prompt: "Log out?"
                    // Lua-config Hyprland first, then the classic dispatcher,
                    // then logind as a last resort.
                    command: ["sh", "-c",
                        "hyprctl dispatch 'hl.dsp.exit()' || hyprctl dispatch exit "
                        + "|| loginctl terminate-user \"$USER\""]
                }
                PowerButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "\uf186"
                    prompt: "Suspend?"
                    command: ["systemctl", "suspend"]
                }
                PowerButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "\uf021"
                    prompt: "Restart?"
                    command: ["systemctl", "reboot"]
                }
                PowerButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "\uf011"
                    prompt: "Shut down?"
                    command: ["systemctl", "poweroff"]
                }
            }
        }
    }

    // ---------- Right strip: login ----------
    Strip {
        id: loginStrip
        x: root.width - width - root.gap
        y: root.gap - (1 - root.loginIn) * root.height
        width: root.loginWidth
        height: root.height - 2 * root.gap

        Column {
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 168
                height: 168

                // Accent frame that turns into place as the strip arrives
                MaterialShape {
                    anchors.fill: parent
                    shape: "cookie12"
                    color: Theme.accent
                    rotation: (1 - root.loginIn) * -120
                }

                MaterialShape {
                    anchors.fill: parent
                    anchors.margins: 4
                    shape: "cookie12"
                    color: Theme.elevated
                }

                Text {
                    anchors.centerIn: parent
                    visible: avatarImage.status !== Image.Ready
                    text: root.user.charAt(0).toUpperCase()
                    color: Theme.accent
                    font { family: Theme.fontMono; pixelSize: 58 }
                }

                Image {
                    id: avatarImage
                    anchors.fill: parent
                    anchors.margins: 10
                    source: root.avatarPath
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    sourceSize { width: 296; height: 296 }
                    visible: false
                }

                MaterialShape {
                    id: avatarMask
                    anchors.fill: avatarImage
                    shape: "cookie12"
                    visible: false
                    layer.enabled: true
                }

                MultiEffect {
                    anchors.fill: avatarImage
                    source: avatarImage
                    visible: avatarImage.status === Image.Ready
                    maskEnabled: true
                    maskSource: avatarMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.user
                color: Theme.fg
                font { family: Theme.fontUi; pixelSize: 24; weight: Font.DemiBold }
            }

            Item { width: 1; height: 8 }

            Rectangle {
                id: passwordBox
                width: parent.width
                height: 56
                radius: height / 2
                color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.75)
                border.width: input.activeFocus ? 2 : 1
                border.color: root.showFailure ? Theme.danger
                    : input.activeFocus ? Theme.accent : Theme.borderSubtle

                transform: Translate { id: nudge }

                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: nudge; property: "x"; to: -12; duration: 50 }
                    NumberAnimation { target: nudge; property: "x"; to: 10; duration: 70 }
                    NumberAnimation { target: nudge; property: "x"; to: -6; duration: 70 }
                    NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
                }

                TextInput {
                    id: input
                    anchors.fill: parent
                    echoMode: TextInput.NoEcho
                    focus: true
                    // Don't let the password change while PAM is checking it.
                    readOnly: root.checking || root.unlocking
                    cursorDelegate: Item {}

                    onTextChanged: root.syncDots()
                    onAccepted: root.tryUnlock()
                    onTextEdited: root.showFailure = false
                    Keys.onEscapePressed: {
                        if (readOnly) return
                        text = ""
                        root.showFailure = false
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: input.text === ""
                    text: "Type your password"
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }

                // One shape per typed character
                Row {
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: dots
                        delegate: MaterialShape {
                            id: dot
                            required property int index
                            property bool born: false
                            readonly property var kinds: ["clover", "triangle",
                                "square", "sunny", "pentagon", "oval", "flower"]

                            width: 17
                            height: 17
                            shape: born ? kinds[index % kinds.length] : "circle"
                            color: Theme.accent
                            scale: born ? 1 : 0
                            rotation: born ? 0 : -90

                            Behavior on scale {
                                NumberAnimation { duration: 250; easing.type: Easing.OutBack }
                            }
                            Behavior on rotation {
                                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                            }

                            Timer {
                                interval: 16
                                running: true
                                onTriggered: dot.born = true
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 4 }

            // Unlock button, which doubles as the loading indicator
            Item {
                id: unlockButton
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76
                height: 76

                property int step: 0
                readonly property var loading: ["sunny", "pentagon", "cookie9",
                    "oval", "clover", "flower"]

                Timer {
                    interval: 320
                    repeat: true
                    running: root.checking
                    onTriggered: unlockButton.step++
                }

                MaterialShape {
                    id: blob
                    anchors.fill: parent
                    color: root.showFailure ? Theme.danger : Theme.accent
                    shape: root.unlocking ? "circle"
                        : root.checking
                            ? unlockButton.loading[unlockButton.step % unlockButton.loading.length]
                        : root.showFailure ? "clover"
                        : unlockMouse.containsMouse ? "sunny"
                        : input.text !== "" ? "cookie12" : "cookie9"

                    NumberAnimation on rotation {
                        running: root.checking
                        from: 0
                        to: 360
                        duration: 1800
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) blob.rotation = 0
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !root.checking
                    text: root.unlocking ? "\uf09c" : "\uf061"
                    color: Theme.bg
                    font { family: Theme.fontIcon; pixelSize: 22 }
                }

                MouseArea {
                    id: unlockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tryUnlock()
                }
            }

            Text {
                width: parent.width
                height: 18
                horizontalAlignment: Text.AlignHCenter
                text: root.showFailure ? root.failureText : ""
                color: Theme.danger
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
        }
    }

    // ---------- Authentication ----------
    PamContext {
        id: pam
        configDirectory: Quickshell.shellDir + "/pam"
        config: "password.conf"

        onPamMessage: {
            if (root.checking && pam.responseRequired) pam.respond(input.text)
        }

        onCompleted: function(result) {
            if (!root.checking) return
            root.checking = false
            if (result === PamResult.Success) {
                root.unlocking = true
                intro.stop()
                outro.start()
                unlockTimer.start()
            } else {
                root.fail(result === PamResult.Failed
                    ? "Wrong password" : "Authentication error")
            }
        }
    }

    ListModel { id: dots }

    // Add or remove single items so only the newest shape animates.
    function syncDots() {
        var wanted = Math.min(input.text.length, 12)
        while (dots.count < wanted) dots.append({})
        while (dots.count > wanted) dots.remove(dots.count - 1)
    }

    function fail(message) {
        root.checking = false
        root.failureText = message
        root.showFailure = true
        input.text = ""
        input.forceActiveFocus()
        shake.restart()
    }

    function tryUnlock() {
        if (input.text === "" || root.checking || root.unlocking) return
        root.showFailure = false
        root.checking = true
        if (!pam.active && !pam.start())
            root.fail("Could not start authentication")
    }
}
