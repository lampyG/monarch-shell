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

    // One identity per page, in StackLayout order.
    readonly property var meta: [
        { name: "Appearance", glyph: "\uf1fc", shape: "flower", color: "#ffb4ab", hint: "Theme, accent and motion" },
        { name: "Frame", glyph: "\uf096", shape: "square", color: "#ffc98b", hint: "The border around your screen" },
        { name: "Desktop", glyph: "\uf108", shape: "cookie9", color: "#ffe08a", hint: "Wallpaper and desktop widgets" },
        { name: "Connectivity", glyph: "\uf0ac", shape: "circle", color: "#c9e88f", hint: "Network and device shortcuts" },
        { name: "Bounce", glyph: "\uf1e3", shape: "sunny", color: "#9fe6a8", hint: "How popups squish and settle" },
        { name: "Hyprland", glyph: "\uf2d2", shape: "pentagon", color: "#8ce6cf", hint: "Compositor controls" },
        { name: "Config", glyph: "\uf013", shape: "cookie12", color: "#8fdcea", hint: "Edit your Hyprland setup" },
        { name: "Profiles", glyph: "\uf2bd", shape: "clover", color: "#93caff", hint: "Save and switch whole looks" },
        { name: "Bluetooth", glyph: "\uf293", shape: "oval", color: "#a9bcff", hint: "Pair and connect devices" },
        { name: "Diagnostics", glyph: "\uf0f1", shape: "triangle", color: "#c3b2ff", hint: "Check that everything works" },
        { name: "Overview", glyph: "\uf009", shape: "square", color: "#dcadff", hint: "Your workspaces at a glance" },
        { name: "Wi-Fi", glyph: "\uf1eb", shape: "cookie9", color: "#f3a9f0", hint: "Find and join networks" },
        { name: "Power", glyph: "\uf011", shape: "sunny", color: "#ffa8d2", hint: "Battery and power modes" },
        { name: "Sound", glyph: "\uf028", shape: "flower", color: "#ffa9bb", hint: "Outputs, inputs and volume" },
        { name: "Clipboard", glyph: "\uf0ea", shape: "cookie12", color: "#e8c4a8", hint: "Things you copied" }
    ]
    readonly property var current: meta[section] || meta[0]
    readonly property color tone: current.color
    readonly property bool animate: !Theme.reduceMotion

    property int section: 0
    onSectionChanged: { sideScroll.ensureVisible(section); if (animate) pageIn.restart() }

    // Launcher can request a page through ShellState; sidebar clicks stay local.
    Connections {
        target: ShellState
        function onSettingsSectionChanged() { win.section = ShellState.settingsSection }
        function onSettingsOpenChanged() { if (ShellState.settingsOpen) win.section = ShellState.settingsSection }
    }

    FocusScope {
        id: card
        anchors.centerIn: parent
        width: Math.min(880, win.width - 48)
        height: Math.min(760, win.height - 64)
        z: 1
        focus: win.visible
        Keys.onEscapePressed: ShellState.hide("settings")

        NumberAnimation on scale {
            id: popIn
            running: false
            from: 0.92; to: 1; duration: 320; easing.type: Easing.OutBack
        }

        Component.onCompleted: if (win.visible) card.forceActiveFocus()

        Connections {
            target: win
            function onVisibleChanged() {
                if (!win.visible) return
                card.forceActiveFocus()
                if (win.animate) popIn.restart()
            }
        }

        MaterialShape {
            anchors.fill: parent
            stretch: true
            shape: "rounded"
            cornerRadius: Theme.radiusL + 4
            color: Theme.bodyFill
            borderColor: Qt.rgba(win.tone.r, win.tone.g, win.tone.b, 0.5)
            borderWidth: 2
            Behavior on borderColor { ColorAnimation { duration: 250 } }
        }

        // Big soft shape in the corner that morphs and drifts with the page.
        Item {
            anchors.fill: parent
            MaterialShape {
                width: 300; height: 300
                x: parent.width - 316; y: parent.height - 316
                shape: win.current.shape
                color: Qt.rgba(win.tone.r, win.tone.g, win.tone.b, 0.08)
                morphDuration: win.animate ? 600 : 0
                RotationAnimation on rotation {
                    running: win.visible && win.animate && Theme.materialShapes
                    from: 0; to: 360; duration: 60000; loops: Animation.Infinite
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.unit * 3
            spacing: Theme.unit * 4

            // Sections.
            ColumnLayout {
                Layout.preferredWidth: 176
                Layout.maximumWidth: 176
                Layout.fillHeight: true
                spacing: Theme.unit

                Text {
                    text: "Settings"
                    color: Theme.fg
                    font { family: Theme.fontUi; pixelSize: 22; weight: Font.Bold }
                    Layout.leftMargin: 8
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
                        var top = index * (36 + Theme.unit)
                        var maxY = Math.max(0, contentHeight - height)
                        if (top < contentY) contentY = Math.max(0, top)
                        else if (top + 36 > contentY + height) contentY = Math.min(maxY, top + 36 - height)
                    }

                    // Slides between rows.
                    Rectangle {
                        width: sideScroll.width
                        height: 36
                        radius: 18
                        y: win.section * (36 + Theme.unit)
                        color: Qt.rgba(win.tone.r, win.tone.g, win.tone.b, 0.2)
                        Behavior on y {
                            enabled: win.animate
                            NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                        }
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }

                    Column {
                        id: sideList
                        width: sideScroll.width
                        spacing: Theme.unit

                        Repeater {
                            model: win.meta
                            delegate: Item {
                                id: nav
                                required property int index
                                required property var modelData
                                readonly property bool selected: index === win.section
                                width: sideList.width
                                height: 36

                                activeFocusOnTab: true
                                Accessible.role: Accessible.PageTab
                                Accessible.name: modelData.name
                                Accessible.onPressAction: nav.open()
                                Keys.onReturnPressed: nav.open()
                                Keys.onSpacePressed: nav.open()
                                function open() { win.section = index; ShellState.settingsSection = index }

                                MaterialShape {
                                    x: 4; width: 28; height: 28
                                    anchors.verticalCenter: parent.verticalCenter
                                    shape: nav.modelData.shape
                                    color: nav.selected ? nav.modelData.color
                                        : Qt.alpha(nav.modelData.color, hover.containsMouse ? 0.35 : 0.16)
                                    rotation: Theme.materialShapes && (nav.selected || hover.containsMouse) ? 45 : 0
                                    scale: nav.selected ? 1.1 : 1
                                    Behavior on rotation { enabled: win.animate; NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                                    Behavior on scale { enabled: win.animate; NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                }
                                CenteredGlyph {
                                    x: 4; width: 28; height: parent.height
                                    glyph: nav.modelData.glyph
                                    color: nav.selected ? "#2a1a1a" : nav.modelData.color
                                    size: 13
                                }
                                Text {
                                    anchors { left: parent.left; leftMargin: 42; verticalCenter: parent.verticalCenter }
                                    text: nav.modelData.name
                                    color: nav.selected || hover.containsMouse || nav.activeFocus ? Theme.fg : Theme.muted
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody; weight: nav.selected ? Font.DemiBold : Font.Normal }
                                }
                                MouseArea {
                                    id: hover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: nav.open()
                                }
                            }
                        }
                    }
                }

                Text {
                    text: "monarch-shell"
                    color: Theme.muted
                    font { family: Theme.fontMono; pixelSize: 10 }
                    Layout.leftMargin: 8
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.unit * 3

                // Page banner: the shape morphs into the new page's shape.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 76
                    radius: Theme.radiusL
                    color: Qt.alpha(win.tone, 0.14)
                    Behavior on color { ColorAnimation { duration: 250 } }

                    MaterialShape {
                        x: 12; width: 54; height: 54
                        anchors.verticalCenter: parent.verticalCenter
                        shape: win.current.shape
                        color: win.tone
                        RotationAnimation on rotation {
                            running: win.visible && win.animate && Theme.materialShapes
                            from: 0; to: 360; duration: 18000; loops: Animation.Infinite
                        }
                    }
                    CenteredGlyph {
                        x: 12; width: 54; height: parent.height
                        glyph: win.current.glyph
                        color: "#2a1a1a"
                        size: 22
                    }
                    Column {
                        anchors { left: parent.left; leftMargin: 82; right: parent.right; rightMargin: 44; verticalCenter: parent.verticalCenter }
                        Text {
                            text: win.current.name
                            color: Theme.fg
                            font { family: Theme.fontUi; pixelSize: 24; weight: Font.Bold }
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: win.current.hint
                            color: Theme.muted
                            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                        }
                    }
                }

            StackLayout {
                id: pages
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                transform: Translate { id: slide }
                ParallelAnimation {
                    id: pageIn
                    NumberAnimation { target: pages; property: "opacity"; from: 0; to: 1; duration: 220 }
                    NumberAnimation { target: slide; property: "y"; from: 28; to: 0; duration: 340; easing.type: Easing.OutBack }
                }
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
                                    readonly property bool picked: modelData.color === Settings.data.accent
                                    shape: picked ? "cookie9" : "circle"
                                    color: modelData.color
                                    scale: picked ? 1.2 : 1
                                    rotation: picked && Theme.materialShapes ? 90 : 0
                                    Behavior on scale { enabled: win.animate; NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                                    Behavior on rotation { enabled: win.animate; NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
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
        }

        IconButton {
            // Middle of the page banner's right end.
            anchors { right: parent.right; rightMargin: Theme.unit * 6; verticalCenter: parent.top; verticalCenterOffset: Theme.unit * 3 + 38 }
            z: 10
            width: 38
            height: 38
            accessibleName: "Close settings"
            glyph: "\uf00d"
            tint: Theme.fg
            onClicked: ShellState.hide("settings")
        }
    }
}
