import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.core

// One transparent full-screen layer per monitor. Everything visible — the
// inverted frame and up to four panel bodies — is drawn by a single shader,
// so shapes can merge. The input mask covers only panels and hover strips.
PanelWindow {
    id: field
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    focusable: true

    WlrLayershell.namespace: "monarch-shell-surface"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    // Draw on the whole output, not inside the usable area carved out by the
    // reservation strips: the frame must occupy exactly that reserved band.
    WlrLayershell.exclusiveZone: -1

    property alias surfaces: shapes.data
    property alias screenCapture: screenCapture
    Item { id: dummyItem; width: 0; height: 0 }

    // The compositor's screencopy includes our own layer surface, so a *live*
    // capture feeds the glass back into itself (each frame re-blurs, re-refracts
    // and re-saturates its own output -> ghost duplicates and colour blow-up).
    // We therefore take ONE still frame at the moment the first popup starts
    // opening (nothing glassy on screen yet) and keep it frozen while any popup
    // is open. See onPopupCountChanged below.
    ScreencopyView {
        id: screenCapture
        captureSource: Theme.glass ? field.screen : null
        live: false
        paintCursor: false
        opacity: 0
        width: field.width
        height: field.height
    }

    readonly property var s0: shapes.children.length > 0 ? shapes.children[0] : null
    readonly property var s1: shapes.children.length > 1 ? shapes.children[1] : null
    readonly property var s2: shapes.children.length > 2 ? shapes.children[2] : null
    readonly property var s3: shapes.children.length > 3 ? shapes.children[3] : null

    readonly property int popupCount:
        (s0 && s0.open ? 1 : 0)
        + (s1 && s1.open ? 1 : 0)
        + (s2 && s2.open ? 1 : 0)
        + (s3 && s3.open ? 1 : 0)
    property int _prevPopupCount: 0
    onPopupCountChanged: {
        // 0 -> N: grab a clean backdrop before any glass is visible.
        // N -> M (N > 0): keep the old still; re-capturing now would include
        // the glass of panels that are already open and make them sample
        // themselves.
        if (_prevPopupCount === 0 && popupCount > 0 && Theme.glass)
            screenCapture.captureFrame()
        _prevPopupCount = popupCount
    }

    Connections {
        target: Theme
        function onGlassChanged() {
            // Theme switched to glass while a popup is already open.
            if (Theme.glass && field.popupCount > 0)
                Qt.callLater(function() { screenCapture.captureFrame() })
        }
    }

    readonly property real contourHidden:
        (Settings.data.hideContour || popupCount > 0) ? 1.0 : 0.0

    mask: Region {
        regions: [
            Region { item: field.s0 ? field.s0.hitArea : dummyItem },
            Region { item: field.s1 ? field.s1.hitArea : dummyItem },
            Region { item: field.s2 ? field.s2.hitArea : dummyItem },
            Region { item: field.s3 ? field.s3.hitArea : dummyItem },
            Region { item: field.s0 && field.s0.contentArea.visible ? field.s0.contentArea : dummyItem },
            Region { item: field.s1 && field.s1.contentArea.visible ? field.s1.contentArea : dummyItem },
            Region { item: field.s2 && field.s2.contentArea.visible ? field.s2.contentArea : dummyItem },
            Region { item: field.s3 && field.s3.contentArea.visible ? field.s3.contentArea : dummyItem }
        ]
    }

    // Draw the shapes first; panel content is added afterwards so it sits on top.
    ShaderEffect {
        id: surfaceShader
        anchors.fill: parent

        readonly property vector2d res: Qt.vector2d(field.width, field.height)
        readonly property real frameThickness: Theme.frameThickness
        readonly property real frameRounding: Theme.frameRounding
        readonly property real contourHidden: field.contourHidden
        readonly property vector4d frameFill: Qt.vector4d(
            Theme.frameFill.r, Theme.frameFill.g, Theme.frameFill.b, Theme.frameFill.a)
        readonly property vector4d bodyFill: Qt.vector4d(
            Theme.bodyFill.r, Theme.bodyFill.g, Theme.bodyFill.b, Theme.bodyFill.a)
        readonly property vector4d edgeFill: Qt.vector4d(
            Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)

        readonly property vector4d b0: field.s0 ? Qt.vector4d(field.s0.bodyX, field.s0.bodyY, field.s0.bodyW, field.s0.bodyH) : Qt.vector4d(-1, -1, 0, 0)
        readonly property vector4d b1: field.s1 ? Qt.vector4d(field.s1.bodyX, field.s1.bodyY, field.s1.bodyW, field.s1.bodyH) : Qt.vector4d(-1, -1, 0, 0)
        readonly property vector4d b2: field.s2 ? Qt.vector4d(field.s2.bodyX, field.s2.bodyY, field.s2.bodyW, field.s2.bodyH) : Qt.vector4d(-1, -1, 0, 0)
        readonly property vector4d b3: field.s3 ? Qt.vector4d(field.s3.bodyX, field.s3.bodyY, field.s3.bodyW, field.s3.bodyH) : Qt.vector4d(-1, -1, 0, 0)

        readonly property vector4d m0: field.s0 ? Qt.vector4d(field.s0.radius, field.s0.link, field.s0.k, field.s0.shaderAlpha) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d m1: field.s1 ? Qt.vector4d(field.s1.radius, field.s1.link, field.s1.k, field.s1.shaderAlpha) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d m2: field.s2 ? Qt.vector4d(field.s2.radius, field.s2.link, field.s2.k, field.s2.shaderAlpha) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d m3: field.s3 ? Qt.vector4d(field.s3.radius, field.s3.link, field.s3.k, field.s3.shaderAlpha) : Qt.vector4d(0, 0, 0, 0)

        fragmentShader: Qt.resolvedUrl("../shaders/surface.frag.qsb")
    }

    Item { id: shapes; anchors.fill: parent }
}
