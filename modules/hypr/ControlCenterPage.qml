import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import "../../core/HyprConfig.js" as HC

// Hyprland Control Center: only options Hyprland itself reports via
// `hyprctl getoption`. Options this Hyprland build does not know are hidden.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true
    Component.onCompleted: HyprlandService.refresh()

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: HyprlandService.missing
                ? "hyprctl was not found on the PATH of this shell."
                : (HyprlandService.ready && Object.keys(HyprlandService.values).length === 0)
                    ? "hyprctl answered but no options could be read. Output: " + (HyprlandService.probeError || "(empty)")
                    : "Changes are sent as Lua through hyprctl eval and only count as applied once read back. They are re-applied by Monarch at login and stored in Monarch's own state, not in your Hyprland config; a Hyprland reload restores your config values."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Text {
            visible: !HyprlandService.writeSupported
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "This Hyprland accepts neither `hyprctl eval` nor `keyword`, so values are read-only here. Edit them in Config Studio. Commands your hyprctl offers:\n"
                + HyprlandService.helpText.split("\n").slice(0, 8).join("\n")
            color: Theme.accent
            font { family: Theme.fontMono; pixelSize: 10 }
        }

        Repeater {
            model: HyprlandService.missing ? [] : HC.OPTIONS.filter(function (o) { return HyprlandService.values[o.key] !== undefined })
            delegate: ColumnLayout {
                id: row
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 0
                enabled: HyprlandService.writeSupported
                opacity: enabled ? 1 : 0.55
                readonly property var cur: HyprlandService.values[modelData.key]
                readonly property string err: HyprlandService.status[modelData.key] || ""

                SettingsToggle {
                    visible: row.modelData.type === "bool"
                    Layout.fillWidth: true
                    label: row.modelData.label
                    detail: row.modelData.key
                    checked: row.cur == 1
                    onToggled: HyprlandService.apply(row.modelData.key, row.cur == 1 ? 0 : 1)
                }
                SettingsSlider {
                    visible: row.modelData.type !== "bool"
                    Layout.fillWidth: true
                    label: row.modelData.label
                    from: row.modelData.min
                    to: row.modelData.max
                    value: Number(row.cur)
                    suffix: ""
                    onMoved: function (v) {
                        var c = Math.max(row.modelData.min, Math.min(row.modelData.max, v))
                        HyprlandService.apply(row.modelData.key,
                            row.modelData.type === "int" ? Math.round(c) : Math.round(c * 100) / 100)
                    }
                }
                Text {
                    visible: row.err !== ""
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: row.err
                    color: Theme.accent
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
            }
        }
        Text {
            visible: HyprlandService.debug !== ""
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            text: HyprlandService.debug
            color: Theme.muted
            font { family: Theme.fontMono; pixelSize: 10 }
        }
    }
}
