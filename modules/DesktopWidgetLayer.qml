import QtQuick
import QtQml
import Quickshell
import qs.components
import qs.core

// Per-monitor desktop widgets + edit overlay. Widget windows use the desktop
// layer and expose only their own rectangle to input; the editor is separate.
Scope {
    id: layer
    required property var screenInfo

    // Instantiator (not Repeater): the delegates are windows, not Items.
    // ScriptModel diffs by value, so dragging never recreates a window.
    Instantiator {
        model: ScriptModel {
            values: DesktopWidgetState.idsForScreen(layer.screenInfo.name)
        }
        delegate: DesktopWidgetWindow {
            required property string modelData
            instanceId: modelData
            screenInfo: layer.screenInfo
        }
    }

    DesktopWidgetEditor {
        screenInfo: layer.screenInfo
        isPrimary: Quickshell.screens.length > 0 && layer.screenInfo === Quickshell.screens[0]
    }
}
