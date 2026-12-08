import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme

// Four invisible strips reserve room on every screen edge so maximized
// windows never cover the frame. They carry no pixels and no input region.
Scope {
    id: reserve
    required property var screenInfo

    component Strip: PanelWindow {
        property string edgeName: "top"
        screen: reserve.screenInfo
        anchors {
            top: edgeName === "top" || edgeName === "left" || edgeName === "right"
            bottom: edgeName === "bottom" || edgeName === "left" || edgeName === "right"
            left: edgeName === "left" || edgeName === "top" || edgeName === "bottom"
            right: edgeName === "right" || edgeName === "top" || edgeName === "bottom"
        }
        implicitWidth: (edgeName === "left" || edgeName === "right") ? Theme.frameThickness : reserve.screenInfo.width
        implicitHeight: (edgeName === "top" || edgeName === "bottom") ? Theme.frameThickness : reserve.screenInfo.height
        exclusiveZone: Theme.frameThickness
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
