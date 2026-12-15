import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.theme
import qs.components
import qs.animations

// Plasma-like overlay for editing desktop widget instances. Every widget has
// a proxy here, so normal widget windows keep their own click-through mask.
PanelWindow {
    id: editor
    required property var screenInfo
    required property bool isPrimary

    screen: screenInfo
    anchors { top: true; bottom: true; left: true; right: true }
    visible: DesktopWidgetState.editMode
    color: "transparent"
    focusable: DesktopWidgetState.editMode

    WlrLayershell.namespace: "monarch-shell-widget-editor"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: DesktopWidgetState.editMode && isPrimary
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1

    Item { id: dummyItem; width: 0; height: 0 }

    Fade {
        id: appear
        target: DesktopWidgetState.editMode ? 1 : 0
        duration: Theme.durNormal
    }

    function filteredDefinitions() {
        var q = searchField.text.trim().toLowerCase()
        var out = []
        var defs = WidgetRegistry.definitions
        for (var i = 0; i < defs.length; i++) {
            var def = defs[i]
            if (!q || def.name.toLowerCase().indexOf(q) >= 0
                || def.description.toLowerCase().indexOf(q) >= 0)
                out.push(def)
        }
        return out
    }

    function nudge(dx, dy) {
        var item = DesktopWidgetState.get(DesktopWidgetState.selectedId)
        if (!item) return
        var step = nudgeShift ? 32 : 8
        DesktopWidgetState.move(item.id,
            Math.round(item.x * screenInfo.width) + dx * step,
            Math.round(item.y * screenInfo.height) + dy * step,
            screenInfo.width, screenInfo.height)
    }
    property bool nudgeShift: false

    function snap(v) { return Math.round(v / 8) * 8 }

    // Grab keyboard focus whenever edit mode starts so shortcuts work at once.
    Connections {
        target: DesktopWidgetState
        function onEditModeChanged() {
            if (DesktopWidgetState.editMode)
                Qt.callLater(function() { editorContent.forceActiveFocus() })
            else
                searchField.text = ""
        }
    }

    Item {
        id: editorContent
        anchors.fill: parent
        opacity: appear.value
        visible: opacity > 0.01
        focus: true

        // Key handling lives on an Item (Keys is not available on windows).
        // A focused TextInput (widget search) accepts its own keys first;
        // anything it ignores, like Escape, bubbles up to here.
        Keys.onEscapePressed: function(event) {
            if (DesktopWidgetState.browserOpen) DesktopWidgetState.browserOpen = false
            else DesktopWidgetState.cancelEdit()
            event.accepted = true
        }
        Keys.onDeletePressed: function(event) {
            if (DesktopWidgetState.selectedId) DesktopWidgetState.remove(DesktopWidgetState.selectedId)
            event.accepted = true
        }
        Keys.onLeftPressed: function(event) { editor.nudgeShift = (event.modifiers & Qt.ShiftModifier) !== 0; editor.nudge(-1, 0); event.accepted = true }
        Keys.onRightPressed: function(event) { editor.nudgeShift = (event.modifiers & Qt.ShiftModifier) !== 0; editor.nudge(1, 0); event.accepted = true }
        Keys.onUpPressed: function(event) { editor.nudgeShift = (event.modifiers & Qt.ShiftModifier) !== 0; editor.nudge(0, -1); event.accepted = true }
        Keys.onDownPressed: function(event) { editor.nudgeShift = (event.modifiers & Qt.ShiftModifier) !== 0; editor.nudge(0, 1); event.accepted = true }
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_D && (event.modifiers & Qt.ControlModifier)) {
                DesktopWidgetState.duplicate(DesktopWidgetState.selectedId)
                event.accepted = true
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.22)
        }

        Item {
            id: grid
            anchors.fill: parent
            opacity: 0.16
            Repeater {
                model: Math.ceil(editorContent.width / 32) + 1
                Rectangle {
                    x: index * 32
                    y: 0
                    width: 1
                    height: editorContent.height
                    color: Theme.accent
                    opacity: index % 4 === 0 ? 0.5 : 0.18
                }
            }
            Repeater {
                model: Math.ceil(editorContent.height / 32) + 1
                Rectangle {
                    x: 0
                    y: index * 32
                    width: editorContent.width
                    height: 1
                    color: Theme.accent
                    opacity: index % 4 === 0 ? 0.5 : 0.18
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                DesktopWidgetState.selectedId = ""
                editorContent.forceActiveFocus()
            }
        }

        Repeater {
            id: proxies
            // ScriptModel diffs by id, so editing a widget never rebuilds its
            // proxy (a rebuild mid-drag would drop the mouse grab).
            model: ScriptModel {
                values: DesktopWidgetState.idsForScreen(editor.screenInfo.name)
            }

            delegate: Item {
                id: proxy
                required property string modelData
                readonly property bool selected: DesktopWidgetState.selectedId === modelData
                // Fresh object on every change so x/y/width/height re-evaluate.
                readonly property var geom: {
                    var item = DesktopWidgetState.get(modelData)
                    return item ? { x: item.x, y: item.y, w: item.w, h: item.h } : { x: 0, y: 0, w: 0, h: 0 }
                }
                readonly property string widgetId: {
                    var item = DesktopWidgetState.get(modelData)
                    return item ? item.widgetId : ""
                }
                readonly property var definition: WidgetRegistry.definition(widgetId)
                readonly property bool backgroundVisible: DesktopWidgetState.backgroundVisible(proxy.modelData)

                x: Math.round(geom.x * editor.screenInfo.width)
                y: Math.round(geom.y * editor.screenInfo.height)
                width: Math.round(geom.w)
                height: Math.round(geom.h)
                z: selected ? 3 : 2

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    radius: Theme.radiusM
                    border.width: selected ? 2 : 1
                    border.color: selected
                        ? Theme.accent
                        : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
                }

                Rectangle {
                    anchors { top: parent.top; left: parent.left; margins: 4 }
                    radius: Theme.radiusS
                    color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.92)
                    Text {
                        anchors {
                            left: parent.left
                            right: parent.right
                            leftMargin: 6
                            rightMargin: 6
                            verticalCenter: parent.verticalCenter
                        }
                        text: proxy.definition ? proxy.definition.name : proxy.widgetId
                        color: Theme.accent
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        elide: Text.ElideRight
                    }
                    width: Math.min(140, Math.max(64, implicitWidth))
                    height: 20
                }

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    // Pointer offset inside the widget, in editor coordinates.
                    property real grabX: 0
                    property real grabY: 0
                    onPressed: function(mouse) {
                        DesktopWidgetState.selectedId = proxy.modelData
                        editorContent.forceActiveFocus()
                        var p = mapToItem(editorContent, mouse.x, mouse.y)
                        grabX = p.x - proxy.x
                        grabY = p.y - proxy.y
                    }
                    onPositionChanged: function(mouse) {
                        if (!pressed) return
                        // Map to the fixed editor space; local mouse.x shifts as
                        // the proxy moves under the cursor.
                        var p = mapToItem(editorContent, mouse.x, mouse.y)
                        DesktopWidgetState.move(proxy.modelData,
                            editor.snap(p.x - grabX), editor.snap(p.y - grabY),
                            editor.screenInfo.width, editor.screenInfo.height)
                    }
                }

                EditButton {
                    anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 36 }
                    glyph: proxy.backgroundVisible ? "\uf0c8" : "\uf070"
                    label: "bg"
                    selected: !proxy.backgroundVisible
                    z: 5
                    onClicked: DesktopWidgetState.toggleBackground(proxy.modelData)
                }

                // Cycle the background shape (rounded, square, cookie, flower, ...).
                EditButton {
                    anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 92 }
                    glyph: "\uf005"
                    label: ""
                    visible: proxy.backgroundVisible
                    z: 5
                    onClicked: DesktopWidgetState.cycleShape(proxy.modelData)
                }

                // Audio visualizer look: bars -> wave -> pulse.
                EditButton {
                    anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 148 }
                    glyph: "\uf0c4"
                    label: "look"
                    visible: proxy.widgetId === "audio-visualizer"
                    z: 5
                    onClicked: {
                        var modes = ["bars", "wave", "pulse"]
                        var index = modes.indexOf(
                            DesktopWidgetState.setting(proxy.modelData, "mode", "bars"))
                        DesktopWidgetState.setSetting(proxy.modelData, "mode",
                            modes[(index + 1) % modes.length])
                    }
                }

                // Wave direction: 90 degrees per click (up -> left -> down -> right).
                EditButton {
                    anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 204 }
                    glyph: "\uf01e"
                    label: "flip"
                    visible: proxy.widgetId === "audio-visualizer"
                    z: 5
                    onClicked: {
                        var dirs = ["up", "left", "down", "right"]
                        var index = dirs.indexOf(
                            DesktopWidgetState.setting(proxy.modelData, "flip", "up"))
                        DesktopWidgetState.setSetting(proxy.modelData, "flip",
                            dirs[(index + 1) % dirs.length])
                    }
                }

                EditButton {
                    anchors { top: parent.top; right: parent.right; margins: 4 }
                    glyph: "\uf00d"
                    label: ""
                    z: 5
                    onClicked: DesktopWidgetState.remove(proxy.modelData)
                }

                Rectangle {
                    id: resizeGrip
                    anchors { bottom: parent.bottom; right: parent.right; margins: 4 }
                    width: 16
                    height: 16
                    color: selected ? Theme.accent : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                    radius: 3
                    z: 5
                    MouseArea {
                        anchors.fill: parent
                        preventStealing: true
                        cursorShape: Qt.SizeFDiagCursor
                        property real startW: 0
                        property real startH: 0
                        property real startPX: 0
                        property real startPY: 0
                        onPressed: function(mouse) {
                            DesktopWidgetState.selectedId = proxy.modelData
                            editorContent.forceActiveFocus()
                            var p = mapToItem(editorContent, mouse.x, mouse.y)
                            startW = proxy.width
                            startH = proxy.height
                            startPX = p.x
                            startPY = p.y
                        }
                        onPositionChanged: function(mouse) {
                            if (!pressed) return
                            var p = mapToItem(editorContent, mouse.x, mouse.y)
                            DesktopWidgetState.resize(proxy.modelData,
                                editor.snap(startW + p.x - startPX),
                                editor.snap(startH + p.y - startPY),
                                editor.screenInfo.width, editor.screenInfo.height)
                        }
                    }
                }
            }
        }

        Item {
            id: toolbar
            x: Theme.frameThickness + Theme.unit * 3
            y: Math.max(Theme.frameThickness + Theme.unit * 3,
                editorContent.height - Theme.frameThickness - 64)
            width: toolbarRow.implicitWidth + Theme.unit * 3
            height: 48
            z: 10

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusM
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.96)
                border.width: 1
                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
            }

            Row {
                id: toolbarRow
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                anchors.margins: Theme.unit
                spacing: Theme.unit

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "DESKTOP WIDGETS"
                    color: Theme.accent
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
                EditButton {
                    glyph: "\uf067"
                    label: "Add"
                    selected: DesktopWidgetState.browserOpen
                    onClicked: DesktopWidgetState.browserOpen = !DesktopWidgetState.browserOpen
                }
                EditButton {
                    glyph: "\uf0c5"
                    label: "Copy"
                    onClicked: DesktopWidgetState.duplicate(DesktopWidgetState.selectedId)
                }
                EditButton {
                    glyph: "\uf0c1"
                    label: "Reset"
                    onClicked: DesktopWidgetState.resetDraft()
                }
                EditButton {
                    glyph: "\uf00d"
                    label: "Close"
                    onClicked: DesktopWidgetState.cancelEdit()
                }
                EditButton {
                    glyph: "\uf00c"
                    label: "Done"
                    selected: true
                    onClicked: DesktopWidgetState.saveEdit()
                }
            }
        }

        Item {
            id: palette
            x: editorContent.width - 296
            y: Math.max(Theme.frameThickness + 16, (editorContent.height - 420) / 2)
            width: 280
            height: Math.min(420, editorContent.height - Theme.frameThickness * 2 - 32)
            z: 11
            opacity: DesktopWidgetState.browserOpen ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation { duration: Theme.reduceMotion ? 0 : Theme.durFast }
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusM
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.97)
                border.width: 1
                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
            }

            Column {
                anchors { fill: parent; margins: Theme.unit * 3 }
                spacing: Theme.unit * 2

                Item {
                    width: parent.width
                    height: 24
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "ADD WIDGET"
                        color: Theme.accent
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    }
                    EditButton {
                        anchors.right: parent.right
                        glyph: "\uf00d"
                        label: ""
                        onClicked: DesktopWidgetState.browserOpen = false
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 34
                    radius: Theme.radiusS
                    color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7)
                    border.width: 1
                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.25)
                    TextInput {
                        id: searchField
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        color: Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    }

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        text: "Search widgets"
                        color: Theme.muted
                        visible: searchField.text === ""
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        MouseArea { anchors.fill: parent; onClicked: searchField.forceActiveFocus() }
                    }
                }

                ListView {
                    id: widgetList
                    width: parent.width
                    height: parent.height - 74
                    clip: true
                    model: ScriptModel { values: editor.filteredDefinitions() }
                    delegate: Item {
                        required property var modelData
                        width: widgetList.width
                        height: 58

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusS
                            color: hover.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14) : "transparent"
                        }

                        Text {
                            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                            text: modelData.glyph
                            color: Theme.accent
                            font { family: Theme.fontIcon; pixelSize: 20 }
                        }
                        Column {
                            anchors {
                                left: parent.left
                                leftMargin: 40
                                right: parent.right
                                rightMargin: 44
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: 2
                            Text {
                                text: modelData.name
                                color: Theme.fg
                                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                            }
                            Text {
                                width: parent.width
                                text: modelData.description
                                color: Theme.muted
                                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                                elide: Text.ElideRight
                            }
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            text: "\uf067"
                            color: Theme.accent
                            font { family: Theme.fontIcon; pixelSize: 16 }
                        }

                        MouseArea {
                            id: hover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                DesktopWidgetState.add(modelData.id, screenInfo.name)
                                DesktopWidgetState.browserOpen = false
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors {
                bottom: toolbar.top
                left: toolbar.left
                bottomMargin: Theme.unit
            }
            color: Theme.muted
            text: "Drag to move · corner to resize · arrows nudge · Del removes · Ctrl+D copies · Esc exits"
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            z: 10
        }
    }

    mask: Region { item: DesktopWidgetState.editMode ? editorContent : dummyItem }
}
