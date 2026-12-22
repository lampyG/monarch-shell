import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.theme
import qs.components
import qs.core
import qs.services
import qs.animations
import qs.modules.network
import qs.modules.bluetooth
import qs.modules.clipboard
import qs.modules.power
import qs.modules.sound

// Bottom surface: one-tap access to the things you change all the time —
// Wi-Fi, Bluetooth, sound, media and the shell switches. Which blocks appear,
// and in what order, is set in the popup editor. Deeper configuration lives in
// the standalone Settings window.
Item {
    id: quick
    anchors.fill: parent
    property var screen: null   // the monitor this panel is on, for recordings
    property bool reveal: false

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property var order: PopupConfig.visibleBlocks("quick")

    // "" shows the default blocks; anything else swaps them for that page.
    readonly property string page: ShellState.quickPage
    readonly property var pageMeta: ({
        "wifi":      { title: "Wi-Fi",     glyph: "\uf1eb", comp: wifiPage },
        "bluetooth": { title: "Bluetooth", glyph: "\uf293", comp: bluetoothPage },
        "clipboard": { title: "Clipboard", glyph: "\uf0ea", comp: clipboardPage },
        "power":     { title: "Power",     glyph: "\uf240", comp: powerPage },
        "sound":     { title: "Sound",     glyph: "\uf028", comp: soundPage }
    })
    readonly property bool paged: page !== "" && pageMeta[page] !== undefined
    property real pageK: paged ? 1 : 0
    Behavior on pageK {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    function componentFor(key) {
        if (key === "wifi") return wifiBlock
        if (key === "bluetooth") return bluetoothBlock
        if (key === "volume") return volumeBlock
        if (key === "battery") return batteryBlock
        if (key === "brightness") return brightnessBlock
        if (key === "profile") return profileBlock
        if (key === "toggles") return togglesBlock
        if (key === "media") return mediaBlock
        if (key === "switches") return switchesBlock
        if (key === "pages") return pagesBlock
        return null
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        anchors.margins: Theme.unit * 2
        opacity: 1 - quick.pageK
        visible: quick.pageK < 1
        contentWidth: width
        contentHeight: stack.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        ColumnLayout {
            id: stack
            width: scroller.width
            spacing: Theme.unit

            Repeater {
                id: slots
                model: quick.order
                delegate: ColumnLayout {
                    id: slot
                    property real riseY: 0
                    transform: Translate { y: slot.riseY }
                    required property string modelData
                    required property int index
                    readonly property var info: PopupConfig.blockDef("quick", modelData)
                    Layout.fillWidth: true
                    spacing: Theme.unit

                    Rectangle {
                        visible: slot.index > 0 && slot.info && slot.info.divider === true
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Theme.borderSubtle
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: quick.componentFor(slot.modelData)
                    }
                }
            }
        }
    }

    // One full page (Wi-Fi, Bluetooth, ...) in place of the default blocks.
    ColumnLayout {
        id: pageHost
        anchors.fill: parent
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit
        opacity: quick.pageK
        visible: quick.pageK > 0
        // Slides in a little from the right while it fades.
        transform: Translate { x: (1 - quick.pageK) * 14 }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.unit
            IconButton {
                glyph: "\uf053"
                accessibleName: "Back to quick access"
                tint: Theme.fg
                onClicked: ShellState.quickPage = ""
            }
            Text {
                text: quick.paged ? quick.pageMeta[quick.page].title : ""
                color: Theme.fg
                Layout.fillWidth: true
                elide: Text.ElideRight
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody + 3; weight: Font.DemiBold }
            }
            Text {
                text: quick.paged ? quick.pageMeta[quick.page].glyph : ""
                color: Theme.muted
                rightPadding: 6
                font { family: Theme.fontIcon; pixelSize: Theme.sizeBody + 3 }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderSubtle
        }
        Loader {
            id: pageLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: quick.paged
            sourceComponent: quick.paged ? quick.pageMeta[quick.page].comp : null
        }
    }

    Component { id: wifiPage; WifiPage { } }
    Component { id: bluetoothPage; BluetoothPage { } }
    Component { id: clipboardPage; ClipboardPage { } }
    Component { id: powerPage; PowerPage { } }
    Component { id: soundPage; SoundPage { } }

    // Connectivity.
    Component {
        id: wifiBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: "\uf1eb"
                label: SystemService.wifiOn ? "Wi-Fi" : "Wi-Fi off"
                tint: SystemService.wifiOn ? Theme.fg : Theme.muted
                selected: SystemService.wifiOn
                onClicked: SystemService.toggleWifi()
            }
            Text {
                text: SystemService.wifiOn ? SystemService.wifiSsid : "disabled"
                color: Theme.muted
                elide: Text.ElideRight
                Layout.fillWidth: true
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
            IconButton {
                glyph: "\uf054"
                size: Theme.sizeBody
                tint: Theme.muted
                accessibleName: "Open wifi page"
                onClicked: ShellState.showQuickPage("wifi")
            }
        }
    }

    Component {
        id: bluetoothBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: "\uf293"
                label: "Bluetooth"
                tint: SystemService.bluetoothOn ? Theme.fg : Theme.muted
                selected: SystemService.bluetoothOn
                onClicked: SystemService.toggleBluetooth()
            }
            Text {
                text: !SystemService.btAdapter ? "no adapter"
                    : SystemService.bluetoothOn ? "on" : "off"
                color: Theme.muted
                Layout.fillWidth: true
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                elide: Text.ElideRight
            }
            IconButton {
                glyph: "\uf054"
                size: Theme.sizeBody
                tint: Theme.muted
                accessibleName: "Open bluetooth page"
                onClicked: ShellState.showQuickPage("bluetooth")
            }
        }
    }

    Component {
        id: volumeBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: SystemService.muted ? "\uf026" : "\uf028"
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
            IconButton {
                glyph: "\uf054"
                size: Theme.sizeBody
                tint: Theme.muted
                accessibleName: "Open sound page"
                onClicked: ShellState.showQuickPage("sound")
            }
        }
    }

    Component {
        id: batteryBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: SystemService.batteryGlyph
                tint: SystemService.batteryPercent <= 15 && !SystemService.batteryCharging
                    ? Theme.danger : Theme.fg
            }
            Text {
                text: SystemService.batteryAvailable
                    ? SystemService.batteryPercent + "%" +
                        (SystemService.batteryCharging ? " · charging" : "")
                    : "no battery"
                color: SystemService.batteryAvailable ? Theme.fg : Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeBody }
                Layout.fillWidth: true
            }
            Rectangle {
                visible: SystemService.batteryAvailable
                Layout.preferredWidth: 56
                Layout.preferredHeight: 5
                radius: 2
                color: Qt.rgba(1, 1, 1, 0.1)
                Rectangle {
                    width: parent.width * SystemService.batteryPercent / 100
                    height: parent.height
                    radius: parent.radius
                    color: SystemService.batteryPercent <= 15
                        ? Theme.danger : Theme.accent
                }
            }
            IconButton {
                glyph: "\uf054"
                size: Theme.sizeBody
                tint: Theme.muted
                accessibleName: "Open power page"
                onClicked: ShellState.showQuickPage("power")
            }
        }
    }

    Component {
        id: brightnessBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: "\uf185"
                accessibleName: "Brightness"
                tint: PowerService.brightnessAvailable ? Theme.fg : Theme.muted
            }
            VolumeSlider {
                Layout.fillWidth: true
                enabled: PowerService.brightnessAvailable
                opacity: PowerService.brightnessAvailable ? 1 : 0.4
                value: PowerService.brightness
                onMoved: function(v) { PowerService.setBrightness(v) }
            }
            Text {
                text: PowerService.brightnessAvailable ? Math.round(PowerService.brightness * 100) + "%" : "n/a"
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }
    }

    Component {
        id: profileBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: PowerService.profile === "performance" ? "\uf0e7"
                    : PowerService.profile === "power-saver" ? "\uf06c" : "\uf24e"
                accessibleName: "Cycle power mode"
                tint: PowerService.profilesAvailable ? Theme.fg : Theme.muted
                selected: PowerService.profilesAvailable && PowerService.profile !== "balanced"
                onClicked: PowerService.cycleProfile()
            }
            Text {
                text: !PowerService.profilesAvailable ? "power modes unavailable"
                    : PowerService.profile === "power-saver" ? "Power saver"
                    : PowerService.profile === "performance" ? "Performance" : "Balanced"
                color: Theme.muted
                Layout.fillWidth: true
                elide: Text.ElideRight
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
        }
    }

    Component {
        id: togglesBlock
        RowLayout {
            spacing: Theme.unit
            IconButton {
                Layout.fillWidth: true
                glyph: "\uf072"
                label: "Airplane"
                selected: PowerService.airplane
                tint: Theme.muted
                onClicked: PowerService.toggleAirplane()
            }
            IconButton {
                Layout.fillWidth: true
                visible: PowerService.nightLightAvailable
                glyph: "\uf186"
                label: "Night light"
                selected: PowerService.nightLight
                tint: Theme.muted
                onClicked: PowerService.toggleNightLight()
            }
        }
    }

    Component {
        id: pagesBlock
        RowLayout {
            spacing: Theme.unit
            Repeater {
                model: [
                    { key: "wifi",      glyph: "\uf1eb", label: "Wi-Fi" },
                    { key: "bluetooth", glyph: "\uf293", label: "Bluetooth" },
                    { key: "sound",     glyph: "\uf028", label: "Sound" },
                    { key: "power",     glyph: "\uf240", label: "Power" },
                    { key: "clipboard", glyph: "\uf0ea", label: "Clipboard" }
                ]
                // Each button sits centred in an equal cell so the hover
                // shape stays round and the row spaces out evenly.
                delegate: Item {
                    id: cell
                    required property var modelData
                    readonly property bool current: ShellState.quickPage === modelData.key
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    IconButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        glyph: cell.modelData.glyph
                        accessibleName: cell.modelData.label
                        tint: cell.current ? Theme.accent : Theme.muted
                        onClicked: ShellState.showQuickPage(cell.modelData.key)
                    }
                    // Underline marks the page that is open.
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        height: 3
                        radius: height / 2
                        color: Theme.accent
                        width: cell.current ? 22 : 0
                        opacity: cell.current ? 1 : 0
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                }
            }
        }
    }

    Component {
        id: mediaBlock
        RowLayout {
            spacing: Theme.unit * 2
            IconButton { glyph: "\uf060"; tint: Theme.muted; onClicked: if (quick.player) quick.player.previous() }
            IconButton {
                glyph: quick.player && quick.player.isPlaying ? "\uf04c" : "\uf04b"
                tint: Theme.accent
                onClicked: if (quick.player) quick.player.togglePlaying()
            }
            IconButton { glyph: "\uf061"; tint: Theme.muted; onClicked: if (quick.player) quick.player.next() }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: quick.player ? quick.player.trackTitle : "No media"
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                Text {
                    text: quick.player ? quick.player.trackArtist : ""
                    color: Theme.muted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
            }
        }
    }

    // Shell switches.
    Component {
        id: switchesBlock
        GridLayout {
            columns: 2
            columnSpacing: Theme.unit
            rowSpacing: Theme.unit

            IconButton {
                Layout.fillWidth: true
                glyph: "\uf1fc"
                label: Theme.glass ? "theme: glass" : "theme: monarch"
                selected: Theme.glass
                tint: Theme.muted
                onClicked: Settings.set("theme", Theme.glass ? "monarch" : "glass")
            }
            IconButton {
                Layout.fillWidth: true
                glyph: DesktopWidgetState.editMode ? "\uf00c" : "\uf0c8"
                label: "edit desktop widgets"
                selected: DesktopWidgetState.editMode
                tint: Theme.muted
                onClicked: {
                    ShellState.closeAll()
                    DesktopWidgetState.toggleEdit()
                }
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                glyph: "\uf2d0"
                label: "edit popups"
                selected: PopupEditState.editMode
                tint: Theme.muted
                onClicked: PopupEditState.toggle()
            }
            IconButton {
                Layout.fillWidth: true
                glyph: Settings.data.hideContour ? "\uf070" : "\uf06e"
                label: "hide contour"
                selected: Settings.data.hideContour
                tint: Theme.muted
                onClicked: Settings.set("hideContour", !Settings.data.hideContour)
            }
            IconButton {
                Layout.fillWidth: true
                glyph: "\uf11c"
                label: Settings.data.reduceMotion ? "reduced motion: on" : "reduced motion: off"
                selected: Settings.data.reduceMotion
                tint: Theme.muted
                onClicked: Settings.set("reduceMotion", !Settings.data.reduceMotion)
            }
            // Screen recording. Idle: pick region / full screen; recording: one stop button.
            IconButton {
                Layout.fillWidth: true
                visible: !RecorderService.recording
                glyph: "\uf125"
                label: RecorderService.selecting ? "cancel selection" : "record region"
                tint: RecorderService.selecting ? Theme.accent : Theme.muted
                onClicked: {
                    if (RecorderService.selecting) {
                        RecorderService.stop()
                        return
                    }
                    ShellState.closeAll()
                    RecorderService.startRegion()
                }
            }
            IconButton {
                Layout.fillWidth: true
                visible: !RecorderService.recording && !RecorderService.selecting
                glyph: "\uf108"
                label: "record screen"
                tint: Theme.muted
                onClicked: {
                    ShellState.closeAll()
                    RecorderService.startScreen(quick.screen ? quick.screen.name : "")
                }
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: !RecorderService.recording && !RecorderService.selecting
                glyph: "\uf130"
                label: RecorderService.audio ? "record audio: on" : "record audio: off"
                selected: RecorderService.audio
                tint: Theme.muted
                onClicked: RecorderService.toggleAudio()
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: RecorderService.recording
                glyph: "\uf04d"
                label: "stop recording  " + RecorderService.elapsedText
                selected: true
                tint: "#ff5555"
                onClicked: RecorderService.stop()
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                glyph: "\uf013"
                label: "open settings"
                tint: Theme.muted
                onClicked: ShellState.show("settings")
            }
        }
    }

    // Collect the live block delegates so the shared stagger can cascade them
    // in configured order (the list changes with the popup editor).
    function slotItems() {
        var out = []
        for (var i = 0; i < slots.count; i++) {
            var item = slots.itemAt(i)
            if (item) out.push(item)
        }
        return out
    }

    StaggeredReveal {
        trigger: quick.reveal
        targets: quick.slotItems()
    }
}
