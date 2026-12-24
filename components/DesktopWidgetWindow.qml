import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import "../core/Monitors.js" as Monitors
import qs.theme

// One floating desktop widget. It never takes keyboard focus. On the desktop
// layer its own rectangle takes clicks; raised above windows it is click-through.
// Edit Mode input is handled by DesktopWidgetEditor's overlay proxies.
PanelWindow {
    id: window
    required property string instanceId
    required property var screenInfo

    // Looked up by id on every change. Returns a fresh object each time so
    // dependants re-evaluate when the instance is edited in place.
    readonly property var geom: {
        var item = DesktopWidgetState.get(instanceId)
        return item ? { x: item.x, y: item.y, w: item.w, h: item.h } : { x: 0, y: 0, w: 0, h: 0 }
    }
    // Strings only notify on a real change, so the Loader isn't reset by drags.
    readonly property string widgetId: {
        var item = DesktopWidgetState.get(instanceId)
        return item ? item.widgetId : ""
    }
    readonly property bool bare: WidgetRegistry.bare(widgetId)
    readonly property bool backgroundVisible: DesktopWidgetState.backgroundVisible(instanceId)
    readonly property string backgroundShape: DesktopWidgetState.shapeFor(instanceId)

    readonly property bool spinnable: DesktopWidgetState.canSpin(instanceId)

    screen: screenInfo
    anchors { left: true; top: true }
    // Keep the widget on screen when its layout came from a larger monitor.
    readonly property var pos: Monitors.clampPosition(geom.x, geom.y, geom.w, geom.h,
        screenInfo.width, screenInfo.height, WidgetRegistry.offscreen(widgetId))
    margins.left: Math.round(pos.x * screenInfo.width)
    margins.top: Math.round(pos.y * screenInfo.height)
    implicitWidth: Math.max(1, Math.round(geom.w))
    implicitHeight: Math.max(1, Math.round(geom.h))
    color: "transparent"
    focusable: false

    // Held on the desktop while editing, so it cannot cover the editor.
    readonly property string level: DesktopWidgetState.editMode
        ? "desktop" : DesktopWidgetState.layerFor(instanceId)

    WlrLayershell.namespace: "monarch-shell-desktop-widget"
    // Bottom is above the wallpaper and below normal windows and shell panels.
    WlrLayershell.layer: level === "overlay" ? WlrLayer.Overlay
        : level === "top" ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // An empty region lets every click and scroll through to what is below.
    mask: Region { item: window.level === "desktop" ? hitArea : null }

    Item {
        id: hitArea
        anchors.fill: parent
    }

    ShapeSpin {
        id: spinner
        mode: window.spinnable ? DesktopWidgetState.spinModeFor(window.instanceId) : "off"
        rpm: DesktopWidgetState.spinSpeedFor(window.instanceId)
        // Bare widgets animate themselves; don't pulse them twice.
        pulse: !window.bare && DesktopWidgetState.pulseFor(window.instanceId)
    }

    // The background pulses; without one, the widget's content does.
    Item {
        anchors.fill: parent
        scale: spinner.scaleFactor

        MaterialShape {
            spinnable: window.spinnable
            angle: spinner.angle
            visible: window.backgroundVisible
            anchors.fill: parent
            stretch: true
            shape: window.backgroundShape
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.92)
            borderWidth: 1
            borderColor: Theme.borderSubtle
        }

        // Specular top edge only makes sense on the rounded-rectangle shape.
        Rectangle {
            visible: window.backgroundVisible && window.backgroundShape === "rounded"
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                topMargin: 1
                leftMargin: Theme.radiusM * 0.6
                rightMargin: Theme.radiusM * 0.6
            }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.15) }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    Loader {
        id: content
        anchors { fill: parent; margins: window.bare ? 0 : Theme.unit * 2 }
        scale: window.backgroundVisible ? 1 : spinner.scaleFactor
        source: WidgetRegistry.component(window.widgetId)
        onLoaded: {
            if (item && "editMode" in item) item.editMode = false
            // Widgets with per-instance settings need their id to read them.
            if (item && "instanceId" in item) item.instanceId = window.instanceId
        }
    }
}
