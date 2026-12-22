import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Bluetooth control: adapter power, scanning, and per-device connect,
// disconnect, pair and forget. Uses the adapter Quickshell exposes through
// SystemService (BlueZ). Scanning stops when the page is hidden or after 30 s.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true

    readonly property var adapter: SystemService.btAdapter
    property var sorted: []
    property string note: ""

    function rank(d) { return d.connected ? 0 : (d.paired || d.bonded) ? 1 : 2 }

    function rebuild() {
        if (!adapter || !adapter.devices) { if (sorted.length) sorted = []; return }
        var list = adapter.devices.values.slice()
        list.sort(function (a, b) {
            return rank(a) - rank(b) || String(a.name || a.address).localeCompare(String(b.name || b.address))
        })
        var key = list.map(function (d) { return d.address }).join("|")
        var old = sorted.map(function (d) { return d.address }).join("|")
        if (key !== old) sorted = list     // reassign only on change so rows keep their state
    }

    function setScan(on) {
        if (!adapter || !adapter.enabled) return
        adapter.discovering = on
        if (on) scanStop.restart(); else scanStop.stop()
    }

    onVisibleChanged: { if (visible) rebuild(); else setScan(false) }
    Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false
    Component.onCompleted: rebuild()

    Timer { id: scanStop; interval: 30000; onTriggered: page.setScan(false) }
    Timer { interval: 1500; repeat: true; running: page.visible; onTriggered: page.rebuild() }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        Text {
            visible: !page.adapter
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "No Bluetooth adapter found. Check that the bluetooth service is running (systemctl status bluetooth) and that an adapter is present."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }

        SettingsToggle {
            visible: !!page.adapter
            Layout.fillWidth: true
            label: "Bluetooth"
            detail: page.adapter ? (page.adapter.enabled ? "on" : "off") : ""
            checked: page.adapter ? page.adapter.enabled : false
            onToggled: SystemService.toggleBluetooth()
        }

        RowLayout {
            visible: !!page.adapter && page.adapter.enabled
            spacing: 6
            IconButton {
                glyph: "\uf002"
                label: page.adapter && page.adapter.discovering ? "Stop scanning" : "Scan for devices"
                tint: Theme.fg
                selected: !!page.adapter && page.adapter.discovering
                onClicked: page.setScan(!page.adapter.discovering)
            }
            Text {
                visible: !!page.adapter && page.adapter.discovering
                text: "Scanning..."
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }
        }

        Text {
            visible: !!page.adapter && page.adapter.enabled && page.sorted.length === 0
            text: "No devices yet. Put a device in pairing mode and scan."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Repeater {
            model: page.adapter && page.adapter.enabled ? page.sorted : []
            delegate: RowLayout {
                id: row
                required property var modelData
                readonly property bool isPaired: !!(modelData.paired || modelData.bonded)
                Layout.fillWidth: true
                spacing: 6

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: row.modelData.name || row.modelData.address
                        color: row.modelData.connected ? Theme.accent : Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    Text {
                        text: (row.modelData.connected ? "Connected" : row.isPaired ? "Paired" : "Available")
                            + (row.modelData.batteryAvailable ? "  ·  " + Math.round(row.modelData.battery * 100) + "%" : "")
                            + "  ·  " + row.modelData.address
                        color: Theme.muted
                        font { family: Theme.fontMono; pixelSize: 10 }
                    }
                }
                IconButton {
                    visible: row.isPaired
                    glyph: row.modelData.connected ? "\uf127" : "\uf0c1"
                    label: row.modelData.connected ? "Disconnect" : "Connect"
                    tint: Theme.fg
                    onClicked: { page.note = ""; if (row.modelData.connected) row.modelData.disconnect(); else row.modelData.connect() }
                }
                IconButton {
                    visible: !row.isPaired
                    glyph: "\uf0c1"
                    label: "Pair"
                    tint: Theme.fg
                    onClicked: { page.note = "Pairing " + (row.modelData.name || row.modelData.address) + "..."; row.modelData.pair() }
                }
                IconButton {
                    visible: row.isPaired
                    glyph: "\uf1f8"
                    label: "Forget"
                    tint: Theme.muted
                    onClicked: row.modelData.forget()
                }
            }
        }

        Text {
            visible: page.note !== ""
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: page.note + " Devices that need a PIN or confirmation may not pair here; Monarch does not provide a BlueZ pairing agent."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
    }
}
