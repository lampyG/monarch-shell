import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.theme
import qs.components
import qs.animations
import qs.modules.studio
import "../core/Layout.js" as LayoutMath
import "../core/Monitors.js" as Monitors

// Monarch Studio's desktop widget canvas, a Plasma-like edit mode. Every
// widget has a proxy here, so normal widget windows keep their own
// click-through mask. Geometry maths lives in core/Layout.js; the panels live
// in modules/studio/. All edits go to the DesktopWidgetState draft, so Done
// commits and Close discards them.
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

    // ---- snapping --------------------------------------------------------

    property bool snapEnabled: true
    readonly property int gridSize: 8
    // Alignment guides currently shown (cleared when a drag ends).
    property var guides: []
    readonly property var screenSize: ({ w: screenInfo.width, h: screenInfo.height })

    // Holding Alt while dragging turns off snapping to other widgets and
    // screen lines (the grid still applies); Shift keeps the aspect ratio.
    function snapOptions(modifiers, widgetId) {
        return {
            keep: WidgetRegistry.offscreen(widgetId) ? Monitors.KEEP : 0,
            grid: snapEnabled ? gridSize : 0,
            threshold: 6,
            inset: Theme.frameThickness,
            snapToOthers: snapEnabled && (modifiers & Qt.AltModifier) === 0,
            keepAspect: (modifiers & Qt.ShiftModifier) !== 0
        }
    }

    function otherRects(selfId) {
        var list = DesktopWidgetState.instancesForScreen(screenInfo.name)
        var out = []
        for (var i = 0; i < list.length; i++) {
            if (list[i].id === selfId) continue
            out.push({
                x: list[i].x * screenInfo.width, y: list[i].y * screenInfo.height,
                w: list[i].w, h: list[i].h
            })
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

    // The inspector lives on the monitor that holds the selected widget.
    readonly property var selectedItem: {
        var it = DesktopWidgetState.get(DesktopWidgetState.selectedId)
        return it ? { screen: it.screen } : null
    }
    readonly property bool inspectorVisible: DesktopWidgetState.editMode
        && selectedItem !== null && selectedItem.screen === screenInfo.name

    // ---- context menu ----------------------------------------------------

    function openWidgetMenu(x, y, id) {
        var bare = DesktopWidgetState.isBare(id)
        var entries = [
            { label: "Duplicate", glyph: "\uf0c5", action: "duplicate" },
            { label: DesktopWidgetState.backgroundVisible(id) ? "Hide background" : "Show background",
                glyph: "\uf070", action: "background", enabled: !bare },
            { label: "Next shape", glyph: "\uf005", action: "shape",
                enabled: bare || DesktopWidgetState.backgroundVisible(id) },
            { label: "Layer: " + DesktopWidgetState.layerLabel(id), glyph: "\uf24d", action: "layer" },
            { label: "Reset to default size", glyph: "\uf0e2", action: "size" }
        ]
        var names = DesktopWidgetState.screenNames()
        var item = DesktopWidgetState.get(id)
        for (var i = 0; i < names.length; i++)
            if (item && names[i] !== item.screen)
                entries.push({ label: "Move to " + names[i], glyph: "\uf108", action: "screen:" + names[i] })
        entries.push({ separator: true })
        entries.push({ label: "Remove", glyph: "\uf1f8", action: "remove", danger: true })
        contextMenu.target = id
        contextMenu.openAt(x, y, entries)
    }

    function openCanvasMenu(x, y) {
        var entries = [
            { label: "Add widget…", glyph: "\uf067", action: "add" },
            { label: "Undo", glyph: "\uf0e2", action: "undo", enabled: DesktopWidgetState.canUndo },
            { label: "Redo", glyph: "\uf01e", action: "redo", enabled: DesktopWidgetState.canRedo }
        ]
        var names = DesktopWidgetState.screenNames()
        for (var i = 0; i < names.length; i++)
            if (names[i] !== screenInfo.name)
                entries.push({ label: "Copy this layout to " + names[i], glyph: "\uf0c5", action: "copyto:" + names[i] })
        contextMenu.target = ""
        contextMenu.openAt(x, y, entries)
    }

    function runMenuAction(action) {
        var id = contextMenu.target
        if (action === "duplicate") DesktopWidgetState.duplicate(id)
        else if (action === "background") DesktopWidgetState.toggleBackground(id)
        else if (action === "layer") DesktopWidgetState.cycleLayer(id)
        else if (action === "shape") DesktopWidgetState.cycleShape(id)
        else if (action === "remove") DesktopWidgetState.remove(id)
        else if (action === "size") resetSize(id)
        else if (action === "add") DesktopWidgetState.browserOpen = true
        else if (action === "undo") DesktopWidgetState.undo()
        else if (action === "redo") DesktopWidgetState.redo()
        else if (action.indexOf("screen:") === 0)
            DesktopWidgetState.moveToScreen(id, action.substring(7))
        else if (action.indexOf("copyto:") === 0) {
            var n = DesktopWidgetState.copyLayout(screenInfo.name, action.substring(7))
            DesktopWidgetState.statusMessage = "Copied " + n + " widget" + (n === 1 ? "" : "s")
                + " to " + action.substring(7)
        }
    }

    function resetSize(id) {
        var item = DesktopWidgetState.get(id)
        var def = item ? WidgetRegistry.definition(item.widgetId) : null
        if (!def) return
        DesktopWidgetState.place(id, {
            x: Math.round(item.x * screenInfo.width), y: Math.round(item.y * screenInfo.height),
            w: def.width, h: def.height
        }, screenInfo.width, screenInfo.height)
    }

    // Grab keyboard focus whenever edit mode starts so shortcuts work at once.
    Connections {
        target: DesktopWidgetState
        function onEditModeChanged() {
            if (DesktopWidgetState.editMode)
                Qt.callLater(function() { editorContent.forceActiveFocus() })
            else {
                editor.guides = []
                contextMenu.close()
            }
        }
    }

    Item {
        id: editorContent
        anchors.fill: parent
        opacity: appear.value
        visible: opacity > 0.01
        focus: true

        // Key handling lives on an Item (Keys is not available on windows).
        // A focused TextInput (library search, inspector fields) accepts its
        // own keys first; anything it ignores, like Escape, bubbles up here.
        Keys.onEscapePressed: function(event) {
            if (contextMenu.open) contextMenu.close()
            else OverlayManager.dismiss()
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
            var ctrl = (event.modifiers & Qt.ControlModifier) !== 0
            var shift = (event.modifiers & Qt.ShiftModifier) !== 0
            if (ctrl && event.key === Qt.Key_D) {
                DesktopWidgetState.duplicate(DesktopWidgetState.selectedId)
                event.accepted = true
            } else if (ctrl && event.key === Qt.Key_Z && !shift) {
                DesktopWidgetState.undo()
                event.accepted = true
            } else if (ctrl && (event.key === Qt.Key_Y || (event.key === Qt.Key_Z && shift))) {
                DesktopWidgetState.redo()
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
            opacity: editor.snapEnabled ? 0.16 : 0.05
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
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
                DesktopWidgetState.selectedId = ""
                editorContent.forceActiveFocus()
                if (mouse.button === Qt.RightButton) editor.openCanvasMenu(mouse.x, mouse.y)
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
                readonly property bool bare: WidgetRegistry.bare(widgetId)
                // Small shapes would disappear under the chrome; the right-click
                // menu, inspector and Delete key still work on them.
                readonly property bool compact: bare && (width < 140 || height < 72)
                // Rect at the start of a resize drag, in screen pixels.
                property var startRect: ({ x: 0, y: 0, w: 0, h: 0 })

                // Same clamp as DesktopWidgetWindow so the proxy sits on the widget.
                readonly property var pos: Monitors.clampPosition(geom.x, geom.y, geom.w, geom.h,
                    editor.screenInfo.width, editor.screenInfo.height, WidgetRegistry.offscreen(widgetId))
                x: Math.round(pos.x * editor.screenInfo.width)
                y: Math.round(pos.y * editor.screenInfo.height)
                width: Math.round(geom.w)
                height: Math.round(geom.h)
                z: selected ? 3 : 2

                Rectangle {
                    anchors.fill: parent
                    color: selected ? Theme.accentFill : "transparent"
                    radius: Theme.radiusM
                    border.width: selected ? 2 : 1
                    border.color: selected
                        ? Theme.accent
                        : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
                }

                Rectangle {
                    visible: !proxy.compact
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
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    // Pointer offset inside the widget, in editor coordinates.
                    property real grabX: 0
                    property real grabY: 0
                    onPressed: function(mouse) {
                        DesktopWidgetState.selectedId = proxy.modelData
                        editorContent.forceActiveFocus()
                        if (mouse.button === Qt.RightButton) {
                            var q = mapToItem(editorContent, mouse.x, mouse.y)
                            editor.openWidgetMenu(q.x, q.y, proxy.modelData)
                            return
                        }
                        // One drag is one undo step.
                        DesktopWidgetState.beginGesture()
                        var p = mapToItem(editorContent, mouse.x, mouse.y)
                        grabX = p.x - proxy.x
                        grabY = p.y - proxy.y
                    }
                    onPositionChanged: function(mouse) {
                        if (!pressed || !(pressedButtons & Qt.LeftButton)) return
                        // Map to the fixed editor space; local mouse.x shifts as
                        // the proxy moves under the cursor.
                        var p = mapToItem(editorContent, mouse.x, mouse.y)
                        var r = LayoutMath.snapMove(
                            { x: p.x - grabX, y: p.y - grabY, w: proxy.width, h: proxy.height },
                            editor.otherRects(proxy.modelData), editor.screenSize,
                            editor.snapOptions(mouse.modifiers, proxy.widgetId))
                        editor.guides = r.guides
                        DesktopWidgetState.place(proxy.modelData,
                            { x: r.x, y: r.y, w: proxy.width, h: proxy.height },
                            editor.screenInfo.width, editor.screenInfo.height)
                    }
                    onReleased: {
                        editor.guides = []
                        DesktopWidgetState.endGesture()
                    }
                    onCanceled: {
                        editor.guides = []
                        DesktopWidgetState.endGesture()
                    }
                }

                EditButton {
                    anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 36 }
                    glyph: proxy.backgroundVisible ? "\uf0c8" : "\uf070"
                    label: "bg"
                    selected: !proxy.backgroundVisible
                    visible: !proxy.bare
                    z: 5
                    onClicked: DesktopWidgetState.toggleBackground(proxy.modelData)
                }

                // Cycle the background shape (rounded, square, cookie, flower, ...).
                EditButton {
                    anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 92 }
                    glyph: "\uf005"
                    label: ""
                    visible: proxy.bare ? !proxy.compact : proxy.backgroundVisible
                    z: 5
                    onClicked: DesktopWidgetState.cycleShape(proxy.modelData)
                }

                EditButton {
                    anchors { top: parent.top; right: parent.right; margins: 4 }
                    glyph: "\uf00d"
                    label: ""
                    visible: !proxy.compact
                    z: 5
                    onClicked: DesktopWidgetState.remove(proxy.modelData)
                }

                ResizeHandles {
                    anchors.fill: parent
                    space: editorContent
                    selected: proxy.selected
                    z: 6
                    onStarted: function(handle) {
                        DesktopWidgetState.selectedId = proxy.modelData
                        editorContent.forceActiveFocus()
                        DesktopWidgetState.beginGesture()
                        proxy.startRect = { x: proxy.x, y: proxy.y, w: proxy.width, h: proxy.height }
                    }
                    onDragged: function(handle, dx, dy, modifiers) {
                        var r = LayoutMath.resizeRect(handle, proxy.startRect, dx, dy,
                            DesktopWidgetState.limitsFor(proxy.widgetId),
                            editor.otherRects(proxy.modelData), editor.screenSize,
                            editor.snapOptions(modifiers, proxy.widgetId))
                        editor.guides = r.guides
                        DesktopWidgetState.place(proxy.modelData, r,
                            editor.screenInfo.width, editor.screenInfo.height)
                    }
                    onFinished: {
                        editor.guides = []
                        DesktopWidgetState.endGesture()
                    }
                }
            }
        }

        SnapGuides {
            anchors.fill: parent
            guides: editor.guides
            z: 8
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
                border.color: Theme.accentBorder
            }

            Row {
                id: toolbarRow
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                anchors.leftMargin: Theme.unit * 2
                spacing: Theme.unit

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "DESKTOP WIDGETS"
                    color: Theme.accent
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
                EditButton {
                    glyph: "\uf0e2"
                    label: "Undo"
                    enabled: DesktopWidgetState.canUndo
                    opacity: enabled ? 1 : 0.4
                    onClicked: DesktopWidgetState.undo()
                }
                EditButton {
                    glyph: "\uf01e"
                    label: "Redo"
                    enabled: DesktopWidgetState.canRedo
                    opacity: enabled ? 1 : 0.4
                    onClicked: DesktopWidgetState.redo()
                }
                EditButton {
                    glyph: "\uf067"
                    label: "Add"
                    selected: DesktopWidgetState.browserOpen
                    onClicked: {
                        DesktopWidgetState.themeOpen = false
                        DesktopWidgetState.browserOpen = !DesktopWidgetState.browserOpen
                    }
                }
                EditButton {
                    glyph: "\uf1fc"
                    label: "Theme"
                    selected: DesktopWidgetState.themeOpen
                    onClicked: {
                        DesktopWidgetState.browserOpen = false
                        DesktopWidgetState.themeOpen = !DesktopWidgetState.themeOpen
                    }
                }
                EditButton {
                    glyph: "\uf0c5"
                    label: "Copy"
                    onClicked: DesktopWidgetState.duplicate(DesktopWidgetState.selectedId)
                }
                EditButton {
                    glyph: "\uf009"
                    label: "Snap"
                    selected: editor.snapEnabled
                    onClicked: editor.snapEnabled = !editor.snapEnabled
                }
                EditButton {
                    glyph: "\uf093"
                    label: "Export"
                    onClicked: DesktopWidgetState.exportLayout()
                }
                EditButton {
                    glyph: "\uf019"
                    label: "Import"
                    onClicked: DesktopWidgetState.importLayout()
                }
                EditButton {
                    glyph: "\uf0e2"
                    label: "Defaults"
                    onClicked: DesktopWidgetState.resetDraft()
                }
                // Monarch Studio navigation: keeps the widget changes, then
                // opens the popup editor.
                EditButton {
                    glyph: "\uf0c9"
                    label: "Panels"
                    onClicked: {
                        DesktopWidgetState.saveEdit()
                        PopupEditState.enter()
                    }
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

        WidgetInspector {
            x: Theme.frameThickness + 16
            y: Math.max(Theme.frameThickness + 16, (editorContent.height - height) / 2)
            width: 280
            height: Math.min(560, editorContent.height - Theme.frameThickness * 2 - 32 - 72)
            z: 11
            screenInfo: editor.screenInfo
            instanceId: DesktopWidgetState.selectedId
            opacity: editor.inspectorVisible ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity {
                NumberAnimation { duration: Theme.reduceMotion ? 0 : Theme.durFast }
            }
        }

        WidgetLibrary {
            x: editorContent.width - 296
            y: Math.max(Theme.frameThickness + 16, (editorContent.height - height) / 2)
            width: 280
            height: Math.min(460, editorContent.height - Theme.frameThickness * 2 - 32)
            z: 11
            opacity: DesktopWidgetState.browserOpen ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity {
                NumberAnimation { duration: Theme.reduceMotion ? 0 : Theme.durFast }
            }
            onCloseRequested: DesktopWidgetState.browserOpen = false
            onAddRequested: function(widgetId) {
                DesktopWidgetState.add(widgetId, editor.screenInfo.name)
                DesktopWidgetState.browserOpen = false
            }
        }

        ThemePanel {
            x: editorContent.width - 296
            y: Math.max(Theme.frameThickness + 16, (editorContent.height - height) / 2)
            width: 280
            height: Math.min(520, editorContent.height - Theme.frameThickness * 2 - 32)
            z: 11
            opacity: DesktopWidgetState.themeOpen ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity {
                NumberAnimation { duration: Theme.reduceMotion ? 0 : Theme.durFast }
            }
            onCloseRequested: DesktopWidgetState.themeOpen = false
        }

        Column {
            anchors {
                bottom: toolbar.top
                left: toolbar.left
                bottomMargin: Theme.unit
            }
            spacing: 2
            z: 10
            Text {
                visible: DesktopWidgetState.statusMessage !== "" && editor.isPrimary
                color: Theme.accent
                text: DesktopWidgetState.statusMessage
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }
            Text {
                color: Theme.muted
                text: "Drag to move · handles resize · Alt skips snapping · Shift keeps ratio · right-click for menu · Ctrl+Z / Ctrl+Shift+Z · Del · Ctrl+D · Esc"
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }
        }

        EditorContextMenu {
            id: contextMenu
            anchors.fill: parent
            z: 20
            // Widget the menu was opened on ("" for the empty canvas).
            property string target: ""
            onTriggered: function(action) { editor.runMenuAction(action) }
        }
    }

    mask: Region { item: DesktopWidgetState.editMode ? editorContent : dummyItem }
}
