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

    edge: PopupConfig.get(popup.popupId, "edge")
    feel: PopupConfig.get(popup.popupId, "feel")
    // Keep a floating popup on screen: a long one centred near a corner would
    // otherwise hang off the edge on shorter monitors.
    centerRatio: {
        var ratio = PopupConfig.get(popup.popupId, "ratio")
        if (popup.popupDef && popup.popupDef.docked) return ratio
        var len = popup.isHorizontal ? popup.screenW : popup.screenH
        if (len <= 0) return ratio
        var half = Math.min(0.5, (popup.along / 2 + 12) / len)
        return Math.max(half, Math.min(1 - half, ratio))
    }
    bodyWidth: PopupConfig.bodyWidth(popup.popupId, popup.screenW, popup.screenH)
    bodyHeight: PopupConfig.bodyHeight(popup.popupId, popup.screenW, popup.screenH)
    // Docked popups sit flush against the frame; the rest float off it.
    gap: popup.popupDef && popup.popupDef.docked ? Theme.frameThickness : Theme.gap
    popupEnabled: PopupConfig.get(popup.popupId, "enabled")
    hoverReveal: PopupConfig.get(popup.popupId, "hoverReveal")
    autoClose: PopupConfig.get(popup.popupId, "autoClose")
}
