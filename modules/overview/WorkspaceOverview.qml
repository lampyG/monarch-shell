import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.theme
import qs.services
import qs.animations
import "../../core/OverviewLayout.js" as L

// Workspace overview: a full-screen overlay per monitor with one glass card per
// Hyprland workspace and a live preview of every window on it. All workspace
// and window state comes from OverviewService (Quickshell's Hyprland objects);
// nothing is mirrored or hardcoded here.
PanelWindow {
    id: win
    required property var screenInfo
    screen: win.screenInfo
    color: "transparent"

    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "monarch-shell-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: win.keyOwner ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ---- which monitors show it, and which one takes the keyboard ----------
    readonly property bool onThisMonitor: Settings.data.overviewMonitors === "all"
        || ShellState.overviewMonitor === "" || ShellState.overviewMonitor === win.screenInfo.name
    readonly property bool wantOpen: ShellState.overviewOpen && win.onThisMonitor
    readonly property bool keyOwner: ShellState.overviewOpen
        && (ShellState.overviewMonitor === "" || ShellState.overviewMonitor === win.screenInfo.name)

    // ---- open/close progress (spring by default, see Settings) -------------
    readonly property string style: Settings.data.overviewStyle
    Spring {
        id: spring
        goal: win.wantOpen ? 1 : 0
        feel: "snappy"
        animated: win.style === "spring" && !Theme.reduceMotion
    }
    property real easeP: win.wantOpen ? 1 : 0
    Behavior on easeP {
        enabled: win.style === "ease" && !Theme.reduceMotion
        NumberAnimation { duration: Settings.data.overviewDuration; easing.type: Easing.OutCubic }
    }
    readonly property real p: win.style === "spring" && !Theme.reduceMotion ? spring.value : win.easeP
    readonly property real pc: Math.max(0, Math.min(1, win.p))
    visible: win.wantOpen || Math.abs(win.p) > 0.005

    // ---- model + layout -----------------------------------------------------
    readonly property var wsList: OverviewService.workspaces(win.screenInfo, Settings.data.overviewMonitors)
    readonly property int gap: ({ compact: 12, cozy: 22, roomy: 36 })[Settings.data.overviewDensity] || 22
    // Card width scales with the screen (logical px) so it is not tiny on 1440p/4K; contents scale with it.
    readonly property real screenFactor: Math.max(1, Math.min(2.5, win.screenInfo.height / 1080))
    readonly property real cardW: Math.max(160, Math.min(Settings.data.overviewCardWidth * win.screenFactor, flick.width))
    readonly property real ui: win.cardW / 300
    readonly property int cols: L.columns(flick.width, win.cardW, win.gap, win.wsList.length + 1)
    readonly property bool multiMonitor: Quickshell.screens.length > 1

    // ---- selection / interaction state -------------------------------------
    readonly property int addId: -9999
    property int selWs: -1            // selected workspace id (addId = "new workspace" card)
    property string selWin: ""        // selected window address, "" = whole workspace
    property int renamingId: win.addId
    property string dragAddr: ""
    property var dragTl: null
    readonly property int selIndex: {
        if (win.selWs === win.addId) return win.wsList.length
        for (var i = 0; i < win.wsList.length; i++) if (win.wsList[i].id === win.selWs) return i
        return -1
    }

    onWantOpenChanged: {
        if (win.wantOpen) {
            win.selWin = ""
            win.renamingId = win.addId
            var cur = FocusState.workspaceFor(win.screenInfo)
            win.selWs = cur > 0 ? cur : (win.wsList.length ? win.wsList[0].id : win.addId)
            if (Settings.data.overviewBlur) shot.captureFrame()
            stage.forceActiveFocus()
        } else {
            win.endDrag(false)
        }
    }
    // A workspace that disappears (last window closed, monitor unplugged) must not leave a dead selection.
    onWsListChanged: if (win.wantOpen && win.selIndex < 0)
        win.selWs = win.wsList.length ? win.wsList[0].id : win.addId

    function close() { ShellState.hide("overview") }

    function setSel(i) {
        var n = win.wsList.length + 1
        if (i < 0 || i >= n) return
        win.selWs = i === n - 1 ? win.addId : win.wsList[i].id
        win.selWin = ""
        Qt.callLater(win.reveal)
    }
    function moveSel(dx, dy) {
        var n = win.wsList.length + 1
        win.setSel(dy === 0 ? L.step(win.selIndex, dx, n) : L.grid(win.selIndex, 0, dy, win.cols, n))
    }
    function cycleWindows(dir) {
        if (win.selIndex < 0 || win.selIndex >= win.wsList.length) return
        var ws = OverviewService.windows(win.wsList[win.selIndex]), cur = -1
        for (var i = 0; i < ws.length; i++) if (OverviewService.address(ws[i]) === win.selWin) cur = i
        var j = L.step(cur, dir, ws.length)
        win.selWin = j < 0 ? "" : OverviewService.address(ws[j])
    }
    function selectedToplevel() {
        if (win.selIndex < 0 || win.selIndex >= win.wsList.length || win.selWin === "") return null
        var ws = OverviewService.windows(win.wsList[win.selIndex])
        for (var i = 0; i < ws.length; i++) if (OverviewService.address(ws[i]) === win.selWin) return ws[i]
        return null
    }
    function activate() {
        if (win.selIndex === win.wsList.length) { OverviewService.createWorkspace(); win.close(); return }
        if (win.selIndex < 0) return
        var t = win.selectedToplevel()
        if (t) OverviewService.focusWindow(t)
        else OverviewService.gotoWorkspace(win.wsList[win.selIndex])
        win.close()
    }
    function reveal() {
        var it = win.selIndex === win.wsList.length ? addCard : rep.itemAt(win.selIndex)
        if (!it) return
        var top = flow.y + it.y, bottom = top + it.height
        if (top < flick.contentY) flick.contentY = Math.max(0, top - 24)
        else if (bottom > flick.contentY + flick.height) flick.contentY = bottom - flick.height + 24
    }

    // Drag a window onto another card; the ghost is a Drag source so each card's DropArea reacts.
    function beginDrag(t, addr, p) { win.dragTl = t; win.dragAddr = addr; win.dragTo(p) }
    function dragTo(p) { ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2 }
    function endDrag(drop) {
        if (win.dragAddr === "") return
        if (drop) ghost.Drag.drop()
        win.dragAddr = ""
        win.dragTl = null
    }

    // ---- backdrop -----------------------------------------------------------
    ScreencopyView {
        id: shot
        anchors.fill: parent
        captureSource: Settings.data.overviewBlur ? win.screenInfo : null
        live: false
        paintCursor: false
    }
    MultiEffect {
        anchors.fill: parent
        source: shot
        visible: Settings.data.overviewBlur && shot.hasContent
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 48
        blur: win.pc
        opacity: win.pc
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: Settings.data.overviewDim * win.pc }
    MouseArea { anchors.fill: parent; onClicked: win.close() }

    // ---- content -------------------------------------------------------------
    Item {
        id: stage
        anchors.fill: parent
        focus: true
        opacity: win.pc
        transformOrigin: Item.Center
        scale: win.style === "none" ? 1 : 1.08 - 0.08 * win.p

        Keys.onPressed: function(e) {
            var vim = Settings.data.overviewVimKeys, k = e.key
            if (k === Qt.Key_Escape) win.close()
            else if (k === Qt.Key_Left || (vim && k === Qt.Key_H)) win.moveSel(-1, 0)
            else if (k === Qt.Key_Right || (vim && k === Qt.Key_L)) win.moveSel(1, 0)
            else if (k === Qt.Key_Up || (vim && k === Qt.Key_K)) win.moveSel(0, -1)
            else if (k === Qt.Key_Down || (vim && k === Qt.Key_J)) win.moveSel(0, 1)
            else if (k === Qt.Key_Tab) win.cycleWindows(1)
            else if (k === Qt.Key_Backtab) win.cycleWindows(-1)
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) win.activate()
            else if (k === Qt.Key_Delete) { var t = win.selectedToplevel(); if (t) OverviewService.closeWindow(t) }
            else if (k === Qt.Key_N) { OverviewService.createWorkspace(); win.close() }
            else if (k === Qt.Key_F2) { if (win.selIndex >= 0 && win.selIndex < win.wsList.length && !OverviewService.isSpecial(win.wsList[win.selIndex])) win.renamingId = win.selWs }
            else if (k >= Qt.Key_1 && k <= Qt.Key_9) {
                for (var i = 0; i < win.wsList.length; i++) if (win.wsList[i].id === k - Qt.Key_0) win.setSel(i)
            }
            else return
            e.accepted = true
        }

        Flickable {
            id: flick
            anchors { fill: parent; topMargin: Theme.frameThickness + 56; bottomMargin: Theme.frameThickness + 64
                      leftMargin: Theme.frameThickness + 40; rightMargin: Theme.frameThickness + 40 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: Math.max(height, flow.height)

            WheelHandler {
                enabled: Settings.data.overviewWheel
                onWheel: function(ev) {
                    if (wheelGate.running) return
                    win.moveSel(ev.angleDelta.y < 0 ? 1 : -1, 0)
                    wheelGate.start()
                }
            }
            Timer { id: wheelGate; interval: 110 }

            Flow {
                id: flow
                width: win.cols * win.cardW + (win.cols - 1) * win.gap
                x: (flick.width - width) / 2
                y: Math.max(0, (flick.height - height) / 2)
                spacing: win.gap

                Repeater {
                    id: rep
                    model: ScriptModel { values: win.wsList }
                    delegate: Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property var ws: modelData
                        readonly property bool special: OverviewService.isSpecial(ws)
                        readonly property bool current: OverviewService.isActive(ws)
                        readonly property bool selected: win.selWs === ws.id
                        readonly property var wins: OverviewService.windows(ws)
                        readonly property real lp: Math.max(0, Math.min(1, (win.p - Math.min(index, 8) * 0.04) / (1 - Math.min(index, 8) * 0.04)))
                        readonly property string label: special ? String(ws.name).replace("special:", "")
                            : (String(ws.name) === String(ws.id) ? String(ws.id) : ws.id + " · " + ws.name)

                        width: win.cardW
                        height: (46 + preview.height + 12) * win.ui
                        opacity: lp
                        scale: win.style === "none" ? 1 : 0.92 + 0.08 * lp
                        transform: Translate { y: win.style === "none" ? 0 : (1 - card.lp) * 26 }

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusL
                            gradient: Gradient {
                                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, card.selected ? 0.17 : 0.10) }
                                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.04) }
                            }
                            border.width: card.selected || drop.containsDrag ? 2 : 1
                            border.color: card.selected || drop.containsDrag ? Theme.accent : Theme.borderSubtle
                            Behavior on border.color { ColorAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { win.selWs = card.ws.id; win.selWin = ""; OverviewService.gotoWorkspace(card.ws); win.close() }
                        }
                        DropArea {
                            id: drop
                            anchors.fill: parent
                            onDropped: function(d) {
                                var t = d.source ? d.source.tl : null
                                if (t && t.workspace !== card.ws) OverviewService.moveWindow(t, card.ws)
                                win.selWs = card.ws.id
                            }
                        }

                        // Contents are laid out at 300px wide and scaled to the card.
                        Item {
                            id: inner
                            width: 300
                            scale: win.ui
                            transformOrigin: Item.TopLeft

                        // Header: label, chips, window count; right-click the label to rename.
                        Item {
                            id: header
                            x: 12; y: 8; width: parent.width - 24; height: 30
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Text {
                                    visible: win.renamingId !== card.ws.id
                                    text: card.label
                                    color: card.current || card.selected ? Theme.accent : Theme.fg
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody + 2; bold: true }
                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.RightButton
                                        onClicked: if (!card.special) win.renamingId = card.ws.id
                                    }
                                }
                                TextInput {
                                    id: renameField
                                    visible: win.renamingId === card.ws.id
                                    width: 140
                                    text: String(card.ws.name) === String(card.ws.id) ? "" : String(card.ws.name)
                                    color: Theme.fg
                                    selectByMouse: true
                                    maximumLength: 32
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody + 2 }
                                    onVisibleChanged: if (visible) { forceActiveFocus(); selectAll() }
                                    onAccepted: { OverviewService.renameWorkspace(card.ws, text); win.renamingId = win.addId; stage.forceActiveFocus() }
                                    Keys.onEscapePressed: function(e) { win.renamingId = win.addId; stage.forceActiveFocus(); e.accepted = true }
                                }
                                Rectangle {
                                    visible: card.current
                                    height: 18; width: activeText.width + 12; radius: 9; color: Theme.accentFill
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { id: activeText; anchors.centerIn: parent; text: "ACTIVE"; color: Theme.accent
                                        font { family: Theme.fontUi; pixelSize: 9; letterSpacing: 1 } }
                                }
                                Rectangle {
                                    visible: card.special
                                    height: 18; width: specialText.width + 12; radius: 9; color: Qt.rgba(1, 1, 1, 0.10)
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { id: specialText; anchors.centerIn: parent; text: "SPECIAL"; color: Theme.muted
                                        font { family: Theme.fontUi; pixelSize: 9; letterSpacing: 1 } }
                                }
                            }
                            Text {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                color: Theme.muted
                                text: (win.multiMonitor && card.ws.monitor ? card.ws.monitor.name + " · " : "")
                                    + card.wins.length + (card.wins.length === 1 ? " window" : " windows")
                                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                            }
                        }

                        // Monitor-shaped preview; windows keep their real aspect ratio.
                        Rectangle {
                            id: preview
                            x: 12; y: 42
                            width: parent.width - 24
                            height: width / OverviewService.aspect(card.ws)
                            radius: Theme.radiusM
                            color: Qt.rgba(0, 0, 0, 0.34)
                            border.color: Qt.rgba(1, 1, 1, 0.06)
                            clip: true

                            Text {
                                visible: card.wins.length === 0
                                anchors.centerIn: parent
                                text: "Empty"
                                color: Theme.muted
                                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                            }

                            Repeater {
                                model: ScriptModel { values: card.wins }
                                delegate: Item {
                                    id: wnd
                                    required property var modelData
                                    readonly property var t: modelData
                                    readonly property var r: OverviewService.rect(t, card.ws)
                                    readonly property string addr: OverviewService.address(t)
                                    readonly property bool over: ma.containsMouse || closeMa.containsMouse
                                    readonly property bool picked: win.selWin === addr && card.selected
                                    readonly property bool hasShot: shotLoader.item ? shotLoader.item.hasContent : false
                                    property bool armed: false

                                    visible: r !== null
                                    x: r ? r.x * preview.width : 0
                                    y: r ? r.y * preview.height : 0
                                    width: r ? Math.max(30, r.w * preview.width) : 0
                                    height: r ? Math.max(24, r.h * preview.height) : 0
                                    z: over || picked ? 10 : 0
                                    scale: over && win.dragAddr === "" ? 1.045 : 1
                                    opacity: win.dragAddr === addr ? 0.3 : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.reduceMotion ? 0 : 150; easing.type: Easing.OutBack } }

                                    onOverChanged: if (!over) armed = false
                                    Timer { interval: 350; running: wnd.over && !wnd.armed && win.dragAddr === ""; onTriggered: wnd.armed = true }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 6
                                        color: Qt.rgba(1, 1, 1, 0.08)
                                        border.width: wnd.picked || wnd.over || wnd.t.activated ? 2 : 1
                                        border.color: wnd.picked || wnd.over ? Theme.accent
                                            : (wnd.t.activated ? Theme.accentBorder : Qt.rgba(1, 1, 1, 0.2))
                                    }
                                    Loader {
                                        id: shotLoader
                                        anchors { fill: parent; margins: 2 }
                                        active: Settings.data.overviewPreviews !== "icons" && wnd.t.wayland !== null
                                        sourceComponent: ScreencopyView {
                                            captureSource: wnd.t.wayland
                                            live: Settings.data.overviewPreviews === "live" && win.wantOpen
                                            paintCursor: false
                                            Component.onCompleted: captureFrame()
                                        }
                                    }
                                    Image {
                                        // Centred while there is no preview, a corner badge once there is one.
                                        source: OverviewService.iconFor(wnd.t)
                                        sourceSize: Qt.size(64, 64)
                                        asynchronous: true
                                        width: wnd.hasShot ? 20 : Math.min(40, Math.min(wnd.width, wnd.height) * 0.55)
                                        height: width
                                        x: wnd.hasShot ? 5 : (wnd.width - width) / 2
                                        y: wnd.hasShot ? wnd.height - height - 5 : (wnd.height - height) / 2
                                    }
                                    Rectangle {
                                        visible: wnd.over && wnd.width > 90 && win.dragAddr === ""
                                        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 4 }
                                        width: Math.min(parent.width - 16, titleText.implicitWidth + 12); height: 18; radius: 9
                                        color: Qt.rgba(0, 0, 0, 0.7)
                                        Text { id: titleText; anchors.centerIn: parent; width: parent.width - 12; elide: Text.ElideRight
                                            text: wnd.t.title; color: Theme.fg; horizontalAlignment: Text.AlignHCenter
                                            font { family: Theme.fontUi; pixelSize: 10 } }
                                    }
                                    // Close appears only after a deliberate hover, and needs its own click.
                                    Rectangle {
                                        visible: wnd.armed
                                        anchors { top: parent.top; right: parent.right; margins: 4 }
                                        width: 20; height: 20; radius: 10
                                        color: closeMa.containsMouse ? Theme.danger : Qt.rgba(0, 0, 0, 0.7)
                                        Text { anchors.centerIn: parent; text: "\uf00d"; color: Theme.fg
                                            font { family: Theme.fontIcon; pixelSize: 10 } }
                                        MouseArea {
                                            id: closeMa
                                            anchors { fill: parent; margins: -3 }
                                            hoverEnabled: true
                                            onClicked: OverviewService.closeWindow(wnd.t)
                                        }
                                    }
                                    MouseArea {
                                        id: ma
                                        anchors.fill: parent
                                        z: -1
                                        hoverEnabled: true
                                        property point start
                                        property bool moved: false
                                        onPressed: function(m) { start = ma.mapToItem(stage, m.x, m.y); moved = false }
                                        onPositionChanged: function(m) {
                                            if (!pressed) return
                                            var q = ma.mapToItem(stage, m.x, m.y)
                                            if (!moved && Math.abs(q.x - start.x) + Math.abs(q.y - start.y) > 12) {
                                                moved = true
                                                win.beginDrag(wnd.t, wnd.addr, q)
                                            }
                                            if (moved) win.dragTo(q)
                                        }
                                        onReleased: {
                                            if (moved) win.endDrag(true)
                                            else { win.selWs = card.ws.id; win.selWin = wnd.addr; OverviewService.focusWindow(wnd.t); win.close() }
                                        }
                                        onCanceled: win.endDrag(false)
                                    }
                                }
                            }
                        }
                    }
                        }
                }

                // "New workspace": click, press Enter on it, or drop a window here.
                Item {
                    id: addCard
                    readonly property bool selected: win.selWs === win.addId
                    readonly property real lp: Math.max(0, Math.min(1, (win.p - Math.min(win.wsList.length, 8) * 0.04) / (1 - Math.min(win.wsList.length, 8) * 0.04)))
                    width: win.cardW
                    height: (46 + 276 / (win.screenInfo.width / win.screenInfo.height) + 12) * win.ui
                    opacity: lp
                    scale: win.style === "none" ? 1 : 0.92 + 0.08 * lp
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusL
                        color: addArea.containsMouse || addDrop.containsDrag ? Theme.hoverFill : Theme.idleFill
                        border.width: addCard.selected || addDrop.containsDrag ? 2 : 1
                        border.color: addCard.selected || addDrop.containsDrag ? Theme.accent : Theme.borderSubtle
                    }
                    Column {
                        anchors.centerIn: parent
                        scale: win.ui
                        spacing: 8
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\uf067"; color: Theme.muted
                            font { family: Theme.fontIcon; pixelSize: 26 } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "New workspace"; color: Theme.muted
                            font { family: Theme.fontUi; pixelSize: Theme.sizeBody } }
                    }
                    MouseArea {
                        id: addArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: { OverviewService.createWorkspace(); win.close() }
                    }
                    DropArea {
                        id: addDrop
                        anchors.fill: parent
                        onDropped: function(d) { if (d.source && d.source.tl) OverviewService.moveWindowToNew(d.source.tl) }
                    }
                }
            }
        }

        // Footer: shortcuts, or the reason the overview is empty.
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.frameThickness + 22 }
            color: OverviewService.lastError !== "" ? Theme.danger : Theme.muted
            text: OverviewService.lastError !== "" ? OverviewService.lastError
                : win.wsList.length === 0 ? "Hyprland is not reporting any workspaces"
                : "Esc close  ·  " + (Settings.data.overviewVimKeys ? "hjkl" : "arrows") + " navigate  ·  Tab windows  ·  Enter open  ·  N new  ·  F2 rename  ·  Del close window"
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 0.5 }
        }

        // Drag ghost (Drag source for the cards' DropAreas).
        Rectangle {
            id: ghost
            property var tl: win.dragTl
            visible: win.dragAddr !== ""
            width: 150; height: 34; radius: 17
            z: 100
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.85)
            Drag.active: win.dragAddr !== ""
            Drag.source: ghost
            Drag.hotSpot.x: width / 2
            Drag.hotSpot.y: height / 2
            Row {
                anchors.centerIn: parent
                spacing: 8
                Image {
                    source: win.dragTl ? OverviewService.iconFor(win.dragTl) : ""
                    sourceSize: Qt.size(32, 32); width: 20; height: 20
                }
                Text {
                    width: 100; elide: Text.ElideRight
                    text: win.dragTl ? win.dragTl.title : ""
                    color: Theme.bg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; bold: true }
                }
            }
        }
    }
}
