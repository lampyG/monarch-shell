import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.components
import qs.core
import qs.services
import qs.modules.hypr
import qs.modules.profiles
import qs.modules.bluetooth
import qs.modules.diagnostics
import qs.modules.overview
import qs.modules.network
import qs.modules.power
import qs.modules.sound
import qs.modules.clipboard

// Standalone Settings app. A focused card floats in the centre of the
// monitor that has keyboard focus; only the card belongs to the input region,
// so the rest of the desktop stays clickable while the app is open.
PanelWindow {
    id: win
    required property var targetScreen

    screen: win.targetScreen
    visible: ShellState.settingsOpen && FocusState.isFocused(win.targetScreen)
    color: "transparent"

    WlrLayershell.namespace: "monarch-shell-settings"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true

    anchors { left: true; right: true; top: true; bottom: true }
    mask: Region { item: card }

    property int section: 0
    onSectionChanged: sideScroll.ensureVisible(section)

    // Launcher can request a page through ShellState; sidebar clicks stay local.
    Connections {
        target: ShellState
        function onSettingsSectionChanged() { win.section = ShellState.settingsSection }
        function onSettingsOpenChanged() { if (ShellState.settingsOpen) win.section = ShellState.settingsSection }
    }

    FocusScope {
        id: card
        anchors.centerIn: parent
        width: 760
        height: Math.min(680, win.height - 96)
        z: 1
        focus: win.visible

        Component.onCompleted: if (win.visible) card.forceActiveFocus()

        Connections {
            target: win
            function onVisibleChanged() { if (win.visible) card.forceActiveFocus() }
        }

        MaterialShape {
            anchors.fill: parent
            stretch: true
            shape: "rounded"
            cornerRadius: Theme.radiusL + 4
            color: Theme.bodyFill
            borderColor: Theme.borderSubtle
            borderWidth: 1
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.unit * 3
            spacing: Theme.unit * 4

            // Sections.
            ColumnLayout {
                Layout.preferredWidth: 150
                Layout.fillHeight: true
                spacing: Theme.unit

                Text {
                    text: "SETTINGS"
                    color: Theme.accent
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
                    Layout.bottomMargin: Theme.unit * 2
                }

                Flickable {
                    id: sideScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: sideList.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    // Keeps the selected section on screen, e.g. when the
                    // launcher jumps straight to a page near the bottom.
                    function ensureVisible(index) {
                        var rowH = 36 + Theme.unit
                        var top = index * rowH
                        var maxY = Math.max(0, contentHeight - height)
                        if (top < contentY) contentY = Math.max(0, top)
                        else if (top + 36 > contentY + height) contentY = Math.min(maxY, top + 36 - height)
                    }

                    ColumnLayout {
                        id: sideList
                        width: sideScroll.width
                        spacing: Theme.unit

                        Repeater {
                            model: ["Appearance", "Frame", "Desktop", "Connectivity", "Bounce", "Hyprland", "Config", "Profiles", "Bluetooth", "Diagnostics", "Overview", "Wi-Fi", "Power", "Sound", "Clipboard"]
                            delegate: Item {
                                id: sectionButton
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                required property int index
                                required property string modelData

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.radiusS
                                    color: sectionButton.index === win.section
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
                                }
                                Text {
                                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                    text: sectionButton.modelData
                                    color: sectionButton.index === win.section ? Theme.accent : Theme.muted
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { win.section = sectionButton.index; ShellState.settingsSection = sectionButton.index }
                                }
                            }
                        }

                    }
                }

                Text {
                    text: "monarch-shell"
                    color: Theme.muted
                    font { family: Theme.fontMono; pixelSize: 10 }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.borderSubtle
            }

            StackLayout {
                id: pages
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: win.section

                // Appearance ------------------------------------------------
                ColumnLayout {
                    spacing: Theme.unit

                    Text {
                        text: "THEME"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.bottomMargin: Theme.unit
                    }
                    RowLayout {
                        spacing: Theme.unit * 2
                        Layout.bottomMargin: Theme.unit
                        IconButton {
                            glyph: "\uf1fc"
                            label: "Monarch"
                            tint: Theme.fg
                            selected: !Theme.glass
                            onClicked: Settings.set("theme", "monarch")
                        }
                        IconButton {
                            glyph: "\uf0c8"
                            label: "Glass"
                            tint: Theme.fg
                            selected: Theme.glass
                            onClicked: Settings.set("theme", "glass")
                        }
                    }

                    Text {
                        text: "ACCENT"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.topMargin: Theme.unit
                        Layout.bottomMargin: Theme.unit
                    }
                    RowLayout {
                        spacing: Theme.unit * 2
                        Layout.bottomMargin: Theme.unit
                        Repeater {
                            model: [
                                { color: "#9bb4ff" },
                                { color: "#38bdf8" },
                                { color: "#facc15" },
                                { color: "#ff6b7a" },
                                { color: "#7ee0a2" },
                                { color: "#c084fc" }
                            ]
                            delegate: Item {
                                width: 30
                                height: 30
                                required property var modelData
                                MaterialShape {
                                    anchors.fill: parent
                                    shape: "circle"
                                    color: modelData.color
                                    borderWidth: modelData.color === Settings.data.accent ? 2 : 0
                                    borderColor: Theme.fg
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Settings.set("accent", modelData.color)
                                }
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }
                    Text {
                        text: "Accent is used when Matugen colours are unavailable."
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        Layout.bottomMargin: Theme.unit * 2
                    }

                    Text {
                        text: "SURFACE & MOTION"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.topMargin: Theme.unit
                        Layout.bottomMargin: Theme.unit
                    }
                    SettingsSlider {
                        label: "Transparency"
                        value: Settings.data.shellTransparency || 0
                        from: 0
                        to: 1
                        percent: true
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("shellTransparency", v) }
                    }
                    SettingsToggle {
                        label: "Reduce motion"
                        detail: "Disable springs and fades"
                        checked: Settings.data.reduceMotion
                        Layout.fillWidth: true
                        onToggled: Settings.set("reduceMotion", !Settings.data.reduceMotion)
                    }

                    Text {
                        text: "POPUP CURVE"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.topMargin: Theme.unit
                    }
                    SettingsChoice {
                        options: Motion.curves
                        current: Settings.data.popupCurve
                        Layout.fillWidth: true
                        onPicked: function(key) { Settings.set("popupCurve", key) }
                    }
                    Text {
                        text: Motion.isSpringCurve(Settings.data.popupCurve)
                            ? "Springs ignore duration; \"Per popup\" keeps each popup's own feel."
                            : "Fixed-duration easing curve."
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    }
                    SettingsSlider {
                        label: "Popup duration (easing curves)"
                        value: Settings.data.popupDuration
                        from: 120
                        to: 900
                        suffix: "ms"
                        enabled: !Motion.isSpringCurve(Settings.data.popupCurve)
                        opacity: enabled ? 1 : 0.4
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("popupDuration", v) }
                    }
                    Item { Layout.fillHeight: true }
                }

                // Frame ------------------------------------------------------
                ColumnLayout {
                    spacing: Theme.unit

                    Text {
                        text: "FRAME GEOMETRY"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.bottomMargin: Theme.unit
                    }
                    SettingsSlider {
                        label: "Thickness"
                        value: Settings.data.frameThickness
                        from: 4
                        to: 40
                        suffix: "px"
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("frameThickness", v) }
                    }
                    SettingsSlider {
                        label: "Corner rounding"
                        value: Settings.data.frameRounding
                        from: 0
                        to: 120
                        suffix: "px"
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("frameRounding", v) }
                    }
                    SettingsSlider {
                        label: "Panel gap"
                        value: Settings.data.gap
                        from: 0
                        to: 120
                        suffix: "px"
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("gap", v) }
                    }
                    SettingsSlider {
                        label: "Melt flare"
                        value: Settings.data.flare
                        from: 0
                        to: 120
                        suffix: "px"
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("flare", v) }
                    }
                    Text {
                        text: "Changes apply to every monitor immediately."
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        Layout.topMargin: Theme.unit
                    }
                    Item { Layout.fillHeight: true }
                }

                // Desktop ----------------------------------------------------
                ColumnLayout {
                    spacing: Theme.unit

                    Text {
                        text: "DESKTOP"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.bottomMargin: Theme.unit
                    }
                    SettingsToggle {
                        label: "Material shapes"
                        detail: "Morphing shapes instead of plain rectangles"
                        checked: Settings.data.materialShapes
                        Layout.fillWidth: true
                        onToggled: Settings.set("materialShapes", !Settings.data.materialShapes)
                    }
                    SettingsToggle {
                        label: "ASCII wallpaper"
                        detail: "Draw the wallpaper as coloured characters"
                        checked: Settings.data.asciiWallpaper
                        onToggled: Settings.set("asciiWallpaper", !Settings.data.asciiWallpaper)
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "Wallpaper transition (ASCII mode uses matrix)"
                        color: Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall + 1 }
                    }
                    SettingsChoice {
                        options: [
                            { key: "circle", label: "Circle" }, { key: "wipe", label: "Wipe" },
                            { key: "diamond", label: "Diamond" }, { key: "blinds", label: "Blinds" },
                            { key: "pixels", label: "Pixels" }, { key: "random", label: "Random" },
                            { key: "none", label: "None" }
                        ]
                        current: Settings.data.wallpaperTransition
                        Layout.fillWidth: true
                        onPicked: function(key) { Settings.set("wallpaperTransition", key) }
                    }
                    SettingsToggle {
                        label: "Hide contour"
                        detail: "Hide the accent line around the frame and popups"
                        checked: Settings.data.hideContour
                        Layout.fillWidth: true
                        onToggled: Settings.set("hideContour", !Settings.data.hideContour)
                    }
                    IconButton {
                        glyph: DesktopWidgetState.editMode ? "\uf00c" : "\uf0c8"
                        label: "edit desktop widgets"
                        tint: Theme.fg
                        selected: DesktopWidgetState.editMode
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.unit * 2
                        onClicked: {
                            ShellState.closeAll()
                            DesktopWidgetState.toggleEdit()
                        }
                    }
                    IconButton {
                        glyph: "\uf2d0"
                        label: "edit popups"
                        tint: Theme.fg
                        selected: PopupEditState.editMode
                        Layout.fillWidth: true
                        onClicked: PopupEditState.toggle()
                    }
                    IconButton {
                        glyph: "\uf03e"
                        label: "open wallpaper chooser"
                        tint: Theme.fg
                        Layout.fillWidth: true
                        onClicked: ShellState.show("side")
                    }
                    Item { Layout.fillHeight: true }
                }

                // Connectivity ----------------------------------------------
                ColumnLayout {
                    spacing: Theme.unit

                    Text {
                        text: "CONNECTIVITY & AUDIO"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.bottomMargin: Theme.unit
                    }
                    SettingsToggle {
                        label: "Wi-Fi"
                        detail: SystemService.wifiOn
                            ? (SystemService.wifiSsid || "connected") : "disabled"
                        checked: SystemService.wifiOn
                        Layout.fillWidth: true
                        onToggled: SystemService.toggleWifi()
                    }
                    SettingsToggle {
                        label: "Bluetooth"
                        detail: SystemService.btAdapter
                            ? (SystemService.bluetoothOn ? "on" : "off") : "no adapter found"
                        checked: SystemService.bluetoothOn
                        enabled: SystemService.btAdapter !== null
                        Layout.fillWidth: true
                        onToggled: SystemService.toggleBluetooth()
                    }
                    SettingsToggle {
                        label: "Sound"
                        detail: SystemService.muted
                            ? "muted" : Math.round(SystemService.volume * 100) + "%"
                        checked: !SystemService.muted
                        Layout.fillWidth: true
                        onToggled: SystemService.toggleMute()
                    }
                    SettingsSlider {
                        label: "Volume"
                        value: SystemService.volume
                        from: 0
                        to: 1
                        percent: true
                        Layout.fillWidth: true
                        onMoved: function(v) { SystemService.setVolume(v) }
                    }
                    IconButton {
                        glyph: "\uf11c"
                        label: "keyboard: " + SystemService.kbCode
                        tint: Theme.fg
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.unit * 2
                        onClicked: SystemService.cycleLayout()
                    }
                    Item { Layout.fillHeight: true }
                }
                // Bounce ----------------------------------------------------
                ColumnLayout {
                    spacing: Theme.unit

                    Text {
                        text: "POPUP BOUNCE"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
                        Layout.bottomMargin: Theme.unit
                    }
                    SettingsSlider {
                        label: "Strength (0% turns it off)"
                        value: Settings.data.bounceStrength
                        from: 0
                        to: 2
                        percent: true
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("bounceStrength", v) }
                    }
                    SettingsSlider {
                        label: "Wobble (how long it jiggles)"
                        value: Settings.data.bounceWobble
                        from: 0
                        to: 1
                        percent: true
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("bounceWobble", v) }
                    }
                    SettingsSlider {
                        label: "Speed"
                        value: Settings.data.bounceSpeed
                        from: 0.5
                        to: 2
                        percent: true
                        Layout.fillWidth: true
                        onMoved: function(v) { Settings.set("bounceSpeed", v) }
                    }
                    IconButton {
                        glyph: "\uf0e2"
                        label: "Reset"
                        tint: Theme.fg
                        onClicked: {
                            Settings.set("bounceStrength", 1)
                            Settings.set("bounceWobble", 0.5)
                            Settings.set("bounceSpeed", 1)
                        }
                    }
                    Text {
                        text: "Open any popup to try your changes. Reduce motion turns bounce off."
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    }
                    Item { Layout.fillHeight: true }
                }

                ControlCenterPage { }
                ConfigStudioPage { }
                ProfilesPage { }
                BluetoothPage { }
                DiagnosticsPage { }
                OverviewSettingsPage { }
                WifiPage { }
                PowerPage { }
                SoundPage { }
                ClipboardPage { }
            }
        }

        IconButton {
            anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 8 }
            glyph: "\uf00d"
            tint: Theme.muted
            onClicked: ShellState.hide("settings")
        }
    }
}
