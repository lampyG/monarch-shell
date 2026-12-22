import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.core
import qs.components

// Settings for the workspace overview (core/Settings.qml: overview* keys).
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true

    component Head: Text {
        Layout.topMargin: Theme.unit * 2
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: 6

        Head { text: "ANIMATION" }
        SettingsChoice {
            options: [{ key: "spring", label: "Spring" }, { key: "ease", label: "Ease" }, { key: "none", label: "None" }]
            current: Settings.data.overviewStyle
            Layout.fillWidth: true
            onPicked: function(k) { Settings.set("overviewStyle", k) }
        }
        SettingsSlider {
            label: "Duration (Ease only)"
            value: Settings.data.overviewDuration; from: 120; to: 900; suffix: "ms"
            Layout.fillWidth: true
            onMoved: function(v) { Settings.set("overviewDuration", v) }
        }
        Text {
            text: "Spring follows the popup curve; \"Reduce motion\" in Appearance turns all of it off."
            color: Theme.muted; font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Head { text: "LAYOUT" }
        SettingsSlider {
            label: "Workspace card width"
            value: Settings.data.overviewCardWidth; from: 200; to: 480; suffix: "px"
            Layout.fillWidth: true
            onMoved: function(v) { Settings.set("overviewCardWidth", v) }
        }
        SettingsChoice {
            options: [{ key: "compact", label: "Compact" }, { key: "cozy", label: "Cozy" }, { key: "roomy", label: "Roomy" }]
            current: Settings.data.overviewDensity
            Layout.fillWidth: true
            onPicked: function(k) { Settings.set("overviewDensity", k) }
        }

        Head { text: "WINDOW PREVIEWS" }
        SettingsChoice {
            options: [{ key: "live", label: "Live" }, { key: "static", label: "Snapshot" }, { key: "icons", label: "Icons only" }]
            current: Settings.data.overviewPreviews
            Layout.fillWidth: true
            onPicked: function(k) { Settings.set("overviewPreviews", k) }
        }
        Text {
            text: "Snapshot captures each window once when the overview opens. Live keeps capturing while it is open and costs more GPU."
            color: Theme.muted; wrapMode: Text.Wrap; Layout.fillWidth: true
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Head { text: "BACKGROUND" }
        SettingsSlider {
            label: "Dimming"
            value: Settings.data.overviewDim; from: 0; to: 0.9; percent: true
            Layout.fillWidth: true
            onMoved: function(v) { Settings.set("overviewDim", v) }
        }
        SettingsToggle {
            label: "Blur background"
            detail: "Blurs a one-time screenshot of the desktop"
            checked: Settings.data.overviewBlur
            Layout.fillWidth: true
            onToggled: Settings.set("overviewBlur", !Settings.data.overviewBlur)
        }

        Head { text: "MONITORS" }
        SettingsChoice {
            options: [{ key: "focused", label: "Focused monitor" }, { key: "all", label: "Every monitor" }]
            current: Settings.data.overviewMonitors
            Layout.fillWidth: true
            onPicked: function(k) { Settings.set("overviewMonitors", k) }
        }
        Text {
            text: "Focused monitor lists every workspace on one screen. Every monitor shows each screen's own workspaces."
            color: Theme.muted; wrapMode: Text.Wrap; Layout.fillWidth: true
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Head { text: "KEYBOARD & MOUSE" }
        SettingsToggle {
            label: "Vim keys (h j k l)"
            detail: "In addition to the arrow keys"
            checked: Settings.data.overviewVimKeys
            Layout.fillWidth: true
            onToggled: Settings.set("overviewVimKeys", !Settings.data.overviewVimKeys)
        }
        SettingsToggle {
            label: "Mouse wheel moves the selection"
            detail: "Off: the wheel scrolls the card list"
            checked: Settings.data.overviewWheel
            Layout.fillWidth: true
            onToggled: Settings.set("overviewWheel", !Settings.data.overviewWheel)
        }
        Text {
            text: "Open it with a Hyprland keybind (see the README), the launcher (>overview) or a right-click on a workspace in the top bar. Inside: Tab cycles windows, Enter opens, N creates a workspace, F2 renames, 1-9 jump, Esc closes."
            color: Theme.muted; wrapMode: Text.Wrap; Layout.fillWidth: true
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        Item { Layout.preferredHeight: Theme.unit * 4 }
    }
}
