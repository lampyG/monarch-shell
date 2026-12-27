import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme

// Four invisible strips reserve room on every screen edge so maximized
// windows never cover the frame. They carry no pixels and no input region.
Scope {
    id: reserve
    required property var screenInfo
    // Extra room reserved on top of the frame on one edge, used while the
    // stretched top bar is pinned so windows never slide under it.
    property real extra: 0
    property string extraEdge: "top"

    component Strip: PanelWindow {
        property string edgeName: "top"
        readonly property real zone: Theme.frameThickness
            + (edgeName === reserve.extraEdge ? reserve.extra : 0)
        screen: reserve.screenInfo
        anchors {
            top: edgeName === "top" || edgeName === "left" || edgeName === "right"
            bottom: edgeName === "bottom" || edgeName === "left" || edgeName === "right"
            left: edgeName === "left" || edgeName === "top" || edgeName === "bottom"
            right: edgeName === "right" || edgeName === "top" || edgeName === "bottom"
        }
        implicitWidth: (edgeName === "left" || edgeName === "right") ? zone : reserve.screenInfo.width
        implicitHeight: (edgeName === "top" || edgeName === "bottom") ? zone : reserve.screenInfo.height
        visible: zone > 0
        exclusiveZone: zone
        focusable: false
        color: "transparent"
        mask: Region {}
        WlrLayershell.namespace: "monarch-shell-reserve-" + edgeName
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    }

    Strip { edgeName: "top" }
    Strip { edgeName: "bottom" }
    Strip { edgeName: "left" }
    Strip { edgeName: "right" }
}
