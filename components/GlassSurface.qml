import QtQuick

// Reusable rounded liquid-glass surface. `backdrop` must be a sibling or
// ancestor-level item, never a parent of this item. In shell rendering,
// translucent panels can instead rely on compositor blur when no backdrop
// capture is available.
Item {
    id: root

    property Item backdrop: null

    property real cornerRadius: 28
    property real refraction: 22
    property real blurRadius: 6
    property real chroma: 0.08
    property real edgeWidth: 26
    property real pressedAmount: 0
    property real hoverAmount: 0
    property point lightDir: Qt.point(-0.6, -0.8)
    property color tint: Qt.rgba(1, 1, 1, 0.06)
    property bool trackMotion: true

    default property alias content: contentItem.data

    function updateRect() {
        if (!backdrop) return
        var p = root.mapToItem(backdrop, 0, 0)
        capture.sourceRect = Qt.rect(p.x, p.y, root.width, root.height)
    }

    onWidthChanged: updateRect()
    onHeightChanged: updateRect()
    onBackdropChanged: updateRect()
    Component.onCompleted: updateRect()

    FrameAnimation {
        running: root.trackMotion && root.visible && root.backdrop !== null
        onTriggered: root.updateRect()
    }

    ShaderEffectSource {
        id: capture
        sourceItem: root.backdrop
        live: true
        hideSource: false
        visible: false
        smooth: true
        width: root.width
        height: root.height
    }

    ShaderEffect {
        anchors.fill: parent
        property variant source: capture
        property size size: Qt.size(root.width, root.height)
        property real radius: root.cornerRadius
        property real refraction: root.refraction
        property real blurRadius: root.blurRadius
        property real chroma: root.chroma
        property real edgeWidth: root.edgeWidth
        property real pressed: root.pressedAmount
        property real hover: root.hoverAmount
        property point lightDir: root.lightDir
        property color tint: root.tint
        fragmentShader: Qt.resolvedUrl("../shaders/liquidglass.frag.qsb")
        supportsAtlasTextures: false
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
