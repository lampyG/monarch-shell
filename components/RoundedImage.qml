import QtQuick

// An image clipped to a rounded rectangle by a shader: anti-aliased corners and
// an inner outline drawn in the same pass. Rectangle.clip ignores its radius and
// layer effects (OpacityMask / MultiEffect) leave the unmasked image visible
// or render nothing under layer-shell, so the mask lives in the fragment shader.
Item {
    id: root

    property alias source: img.source
    // Decode width only; the height follows the file's own aspect ratio.
    property int decodeWidth: 960
    property alias asynchronous: img.asynchronous
    property alias cache: img.cache
    property alias mipmap: img.mipmap
    readonly property alias status: img.status

    property real radius: 14
    property real borderWidth: 0
    property color borderColor: "transparent"

    // The raw image only feeds the shader; it must never paint on its own.
    // Kept at its natural proportions (never stretched to the card); the
    // shader crops it to cover the card.
    Image {
        id: img
        visible: false
        smooth: true
        fillMode: Image.Stretch
        sourceSize.width: root.decodeWidth
        width: implicitWidth
        height: implicitHeight
    }

    ShaderEffect {
        anchors.fill: parent
        property variant source: img
        property size size: Qt.size(root.width, root.height)
        property real radius: root.radius
        property real borderWidth: root.borderWidth
        property real imageAspect: img.implicitHeight > 0 ? img.implicitWidth / img.implicitHeight : 16 / 9
        property color borderColor: root.borderColor
        fragmentShader: Qt.resolvedUrl("../shaders/roundedimage.frag.qsb")
        supportsAtlasTextures: false
        blending: true
    }
}
