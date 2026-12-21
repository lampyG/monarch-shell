import QtQuick
import qs.core
import qs.theme

// A Surface whose placement, size and behaviour come from PopupConfig, so the
// popup editor can change them live. Everything else (content, hover width,
// open state) is set where it is used, exactly as for a plain Surface.
Surface {
    id: popup
    property string popupId: ""

    readonly property var popupDef: PopupConfig.def(popup.popupId)
    readonly property real screenW: popup.parent ? popup.parent.width : 0
    readonly property real screenH: popup.parent ? popup.parent.height : 0

    // Double click on the hover strip stretches the popup across the whole
    // screen along its edge; double click again to restore its set size.
    property bool stretchable: false
    property bool stretched: false
    property real stretchK: (popup.stretchable && popup.stretched) ? 1 : 0
    Behavior on stretchK { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    doubleClickEnabled: popup.stretchable
    // A stretched popup is forcefully pinned (see Surface.forcePinned).
    forcePinned: popup.stretchable && popup.stretched
    onDoubleActivated: popup.stretched = !popup.stretched
    // Stretching or restoring leaves the popup pinned open in ShellState too,
    // so un-stretching does not make it vanish.
    onStretchedChanged: ShellState.show(popup.popupId)

    edge: PopupConfig.get(popup.popupId, "edge")
    feel: PopupConfig.get(popup.popupId, "feel")
    // Keep a floating popup on screen: a long one centred near a corner would
    // otherwise hang off the edge on shorter monitors.
    centerRatio: {
        var base = PopupConfig.get(popup.popupId, "ratio")
        var ratio = base + (0.5 - base) * popup.stretchK
        if (popup.popupDef && popup.popupDef.docked) return ratio
        var len = popup.isHorizontal ? popup.screenW : popup.screenH
        if (len <= 0) return ratio
        var half = Math.min(0.5, (popup.along / 2 + 12) / len)
        return Math.max(half, Math.min(1 - half, ratio))
    }
    bodyWidth: {
        var w = PopupConfig.bodyWidth(popup.popupId, popup.screenW, popup.screenH)
        return popup.isHorizontal ? w + (popup.screenW - w) * popup.stretchK : w
    }
    bodyHeight: {
        var h = PopupConfig.bodyHeight(popup.popupId, popup.screenW, popup.screenH)
        return popup.isHorizontal ? h : h + (popup.screenH - h) * popup.stretchK
    }
    // Docked popups sit flush against the frame; the rest float off it.
    // A stretched docked popup slides flush to the screen edge, covering the
    // frame band instead of leaving an empty strip above it.
    gap: (popup.popupDef && popup.popupDef.docked ? Theme.frameThickness : Theme.gap)
        * (1 - popup.stretchK)
    popupEnabled: PopupConfig.get(popup.popupId, "enabled")
    hoverReveal: PopupConfig.get(popup.popupId, "hoverReveal")
    autoClose: PopupConfig.get(popup.popupId, "autoClose")
}
