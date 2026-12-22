import QtQuick
import qs.theme
import qs.animations
import qs.components
import qs.core

// One morphing panel. It is non-visual geometry plus content: the actual
// pixels are drawn by SurfaceField's shader, so bodies can melt into the frame
// and into each other. Add any content as children of this item.
Item {
    id: root
    anchors.fill: parent
    property string edge: "right"          // top | bottom | left | right
    property string feel: "jelly"
    property real bodyWidth: 280           // cross-axis size
    property real bodyHeight: 360          // along-axis size
    property real centerRatio: 0.5         // position along the edge, 0..1
    property real gap: Theme.gap
    property real hoverWidth: 260
    property real strip: 26
    property real contentFadeStart: 0.6   // lower = content appears earlier while opening
    property bool requestedOpen: false      // driven by ShellState / parent
    property bool hoverOpen: false         // internal hover reveal
    property bool popupEnabled: true       // off = cannot be opened at all
    property bool hoverReveal: true        // open when the pointer touches its edge
    property real glassInset: 0            // glass skips this much of the side facing its screen edge
    property bool stripEnabled: true       // off = no hover strip at all (popup is opened by other means)
    property bool autoClose: true          // hover-opened panels close when the pointer leaves
    property Item glassBackdrop: null
    readonly property bool open: root.popupEnabled && (root.requestedOpen || root.hoverOpen || root.forcePinned)

    // Opt-in: a double click on the strip emits doubleActivated() instead of
    // behaving like two pin toggles.
    property bool doubleClickEnabled: false
    // Keeps the panel open no matter what: hover-out, Escape, outside clicks
    // and pin toggles are all ignored while this is set.
    property bool forcePinned: false

    signal activated()
    signal doubleActivated()
    signal closeRequested()

    // Everything the user writes inside a Surface becomes panel content.
    default property alias content: contentBox.data

    // Give the body a squash/stretch wobble (used when a popup morphs in place).
    function kick(amount) { jelly.kick(amount) }

    function requestClose() {
        if (root.forcePinned) return
        root.hoverOpen = false
        closeTimer.stop()
        root.closeRequested()
    }

    onRequestedOpenChanged: {
        if (!root.requestedOpen) {
            root.hoverOpen = false
            if (closeTimer) closeTimer.stop()
        }
    }

    Keys.onEscapePressed: function(event) {
        root.requestClose()
        event.accepted = true
    }

    readonly property bool isHorizontal: root.edge === "top" || root.edge === "bottom"
    readonly property real along: root.isHorizontal ? root.bodyWidth : root.bodyHeight
    readonly property real across: root.isHorizontal ? root.bodyHeight : root.bodyWidth
    readonly property real centerAlong: root.centerRatio * (root.isHorizontal ? root.width : root.height)

    Spring {
        id: motion
        goal: root.open ? 1 : 0
        feel: root.feel
    }

    // t is the single opening value. 0..0.6 = stretch out, 0.6..1 = detach.
    // A small negative overshoot is kept so closing slides fully off-screen
    // instead of parking a visible bump at the edge.
    readonly property real t: Math.max(-0.3, motion.value)
    // How far past the screen edge the body parks when closed. It must clear
    // the shader's smooth-union reach (max(flare, 32 px dock blend)) plus the
    // frame band, otherwise the blend still bulges the frame into a "hill"
    // until the body is culled at t <= 0 and the hill pops away.
    readonly property real hideMargin: Math.max(Theme.flare, 32) + Theme.frameThickness + 8
    readonly property real nearEdge: root.t <= 0.6
        ? (-root.across - root.hideMargin + (root.across * 0.6 + root.hideMargin) * (root.t / 0.6))
        : (-root.across * 0.4 + (root.gap + root.across * 0.4) * ((root.t - 0.6) / 0.4))
    readonly property real link: Math.max(0, Math.min(1, 1 - (root.t - 0.6) / 0.4))
    readonly property real k: root.link * Theme.flare * Math.min(1, root.along / (Theme.flare * 1.5))
    readonly property real radius: Math.min(Theme.radiusL, root.along / 2, root.across / 2)
    readonly property real shaderAlpha: Math.max(0, Math.min(1, root.t / 0.25))

    // Where the body sits without any wobble.
    readonly property real restX: root.edge === "left" ? root.nearEdge
        : root.edge === "right" ? (root.width - root.across - root.nearEdge)
        : root.centerAlong - root.along / 2
    readonly property real restY: root.edge === "top" ? root.nearEdge
        : root.edge === "bottom" ? (root.height - root.across - root.nearEdge)
        : root.centerAlong - root.along / 2
    readonly property real restW: root.isHorizontal ? root.along : root.across
    readonly property real restH: root.isHorizontal ? root.across : root.along

    Jelly {
        id: jelly
        open: root.open
        value: motion.value
    }

    // Squash and stretch. Capped in pixels so big panels don't deform wildly,
    // and faded out near the parked position so nothing peeks past the edge.
    readonly property real squish: jelly.squish * Settings.data.bounceStrength
        * Math.max(0, Math.min(1, root.t / 0.25))
    readonly property real alongScale: 1 + root.squish * Math.min(0.12, 56 / Math.max(1, root.along))
    readonly property real acrossScale: 1 - root.squish * Math.min(0.14, 56 / Math.max(1, root.across))
    readonly property real scaleX: root.isHorizontal ? root.alongScale : root.acrossScale
    readonly property real scaleY: root.isHorizontal ? root.acrossScale : root.alongScale

    // Scale around the middle of the side facing the screen edge, so the neck
    // stays attached while the body wobbles.
    readonly property real anchorX: root.edge === "left" ? root.restX
        : root.edge === "right" ? root.restX + root.restW
        : root.restX + root.restW / 2
    readonly property real anchorY: root.edge === "top" ? root.restY
        : root.edge === "bottom" ? root.restY + root.restH
        : root.restY + root.restH / 2

    // The deformed body, as drawn by the shader.
    readonly property real bodyX: root.anchorX + (root.restX - root.anchorX) * root.scaleX
    readonly property real bodyY: root.anchorY + (root.restY - root.anchorY) * root.scaleY
    readonly property real bodyW: root.restW * root.scaleX
    readonly property real bodyH: root.restH * root.scaleY

    z: root.open ? 10 : 0

    // Hover strip that stays live even while the body is closed.
    property real stripLength: Math.min(root.hoverWidth, root.along + 80)
    MouseArea {
        id: strip
        hoverEnabled: true
        x: root.isHorizontal ? root.centerAlong - root.stripLength / 2
          : (root.edge === "left" ? 0 : root.width - root.strip)
        y: root.isHorizontal ? (root.edge === "top" ? 0 : root.height - root.strip)
          : root.centerAlong - root.stripLength / 2
        // A disabled popup gives up its strip so it no longer eats input.
        width: root.popupEnabled && root.stripEnabled ? (root.isHorizontal ? root.stripLength : root.strip) : 0
        height: root.popupEnabled && root.stripEnabled ? (root.isHorizontal ? root.strip : root.stripLength) : 0
        enabled: root.popupEnabled && root.stripEnabled
        onEntered: if (root.hoverReveal) root.hoverOpen = true

        // State before the last single click, so a double click can undo the
        // pin toggle its first click caused.
        property bool pinBefore: false
        property bool hoverBefore: false
        property bool swallowClick: false

        onClicked: {
            if (strip.swallowClick) return
            strip.pinBefore = root.requestedOpen
            strip.hoverBefore = root.hoverOpen
            if (root.forcePinned) return
            // Without auto-close a hover-opened panel needs a way to shut.
            if (!root.autoClose && root.hoverOpen && !root.requestedOpen) root.requestClose()
            else root.activated()
        }
        onDoubleClicked: {
            if (!root.doubleClickEnabled) return
            strip.swallowClick = true
            // The first click already toggled the pin; put it back.
            if (root.requestedOpen !== strip.pinBefore) root.activated()
            root.hoverOpen = strip.hoverBefore
            root.doubleActivated()
        }
        onReleased: if (strip.swallowClick) swallowReset.start()

        Timer {
            id: swallowReset
            interval: 0
            onTriggered: strip.swallowClick = false
        }
    }

    // Content fades in only while the neck is snapping (the second half).
    readonly property real contentOpacity: Math.max(0, Math.min(1,
        (root.t - root.contentFadeStart) / (1 - root.contentFadeStart)))
    // True exactly when content pixels start appearing. Popups use this to
    // time their staggered entrance instead of guessing from `open`.
    readonly property bool contentShowing: root.contentOpacity > 0.01
    Item {
        id: contentBox
        // Laid out at rest size and scaled, so layouts don't reflow every frame.
        x: root.restX + Theme.unit * 2
        y: root.restY + Theme.unit * 2
        width: Math.max(0, root.restW - Theme.unit * 4)
        height: Math.max(0, root.restH - Theme.unit * 4)
        transform: Scale {
            origin.x: root.anchorX - contentBox.x
            origin.y: root.anchorY - contentBox.y
            xScale: root.scaleX
            yScale: root.scaleY
        }
        opacity: root.contentOpacity
        visible: opacity > 0.01

        // Attached to the content box itself (not the full-screen root) and
        // non-blocking: a blocking handler on an open popup swallowed hover
        // for every popup strip underneath, so hover-reveal stopped working
        // while any popup was open.
        HoverHandler {
            id: contentHover
            blocking: false
            enabled: contentBox.visible
        }

        GlassSurface {
            anchors.fill: parent
            anchors.topMargin: root.edge === "top" ? root.glassInset : 0
            anchors.bottomMargin: root.edge === "bottom" ? root.glassInset : 0
            z: -1
            opacity: Theme.shellOpacity
            visible: Theme.glass && root.glassBackdrop !== null
                && root.glassBackdrop.hasContent
            backdrop: root.glassBackdrop
            cornerRadius: Math.max(0, root.radius - Theme.unit)
            edgeWidth: 26
            refraction: 22
            blurRadius: 6
            chroma: 0.08
            tint: Qt.rgba(1, 1, 1, 0.04)
        }
    }

    readonly property bool hovered: strip.containsMouse || contentHover.hovered
    onHoveredChanged: {
        if (root.hovered) closeTimer.stop()
        else closeTimer.restart()
    }

    Timer {
        id: closeTimer
        interval: 300
        onTriggered: {
            if (!root.hovered && root.autoClose) root.hoverOpen = false
        }
    }

    // Exposed to SurfaceField for the input mask and shader uniforms.
    readonly property alias hitArea: strip
    readonly property alias contentArea: contentBox
}
