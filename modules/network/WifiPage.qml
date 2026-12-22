import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Wi-Fi: radio switch, nearby networks, connect (with password), disconnect,
// forget, and hidden networks. Scans while the page is visible.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true

    // SSID whose password row is open, and the hidden-network form state.
    property string askSsid: ""
    property bool hiddenOpen: false

    function signalLabel(s) { return s >= 75 ? "excellent" : s >= 50 ? "good" : s >= 25 ? "fair" : "weak" }

    function tryConnect(ssid, edit) {
        NetworkService.connect(ssid, edit ? edit.text : "", false)
        page.askSsid = ""
        if (edit) edit.clear()
    }

    onVisibleChanged: {
        if (visible) NetworkService.refresh(true)
        else { askSsid = ""; hiddenOpen = false }
    }
    Component.onCompleted: if (visible) NetworkService.refresh(true)

    Timer {
        interval: 10000
        repeat: true
        running: page.visible && SystemService.wifiOn
        onTriggered: NetworkService.refresh(true)
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        Text {
            visible: !NetworkService.available
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "nmcli was not found, so Wi-Fi cannot be managed here. Install NetworkManager (pacman -S networkmanager) and make sure the NetworkManager service is running."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }

        SettingsToggle {
            visible: NetworkService.available
            Layout.fillWidth: true
            label: "Wi-Fi"
            detail: !SystemService.wifiOn ? "off"
                : SystemService.wifiSsid !== ""
                    ? "Connected to " + SystemService.wifiSsid + (NetworkService.ip !== "" ? "  ·  " + NetworkService.ip : "")
                    : "on, not connected"
            checked: SystemService.wifiOn
            onToggled: SystemService.toggleWifi()
        }

        RowLayout {
            visible: NetworkService.available && SystemService.wifiOn
            spacing: 6
            IconButton {
                glyph: "\uf021"
                label: "Rescan"
                tint: Theme.fg
                selected: NetworkService.scanning
                onClicked: NetworkService.refresh(true)
            }
            IconButton {
                glyph: "\uf070"
                label: "Hidden network"
                tint: Theme.fg
                selected: page.hiddenOpen
                onClicked: page.hiddenOpen = !page.hiddenOpen
            }
            Text {
                visible: NetworkService.scanning
                text: "Scanning..."
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }
        }

        // Hidden network form.
        ColumnLayout {
            visible: page.hiddenOpen && SystemService.wifiOn
            Layout.fillWidth: true
            spacing: 6
            LineEdit {
                id: hiddenSsid
                Layout.fillWidth: true
                placeholder: "Network name (SSID)"
                onAccepted: hiddenPass.focusInput()
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                LineEdit {
                    id: hiddenPass
                    Layout.fillWidth: true
                    password: true
                    placeholder: "Password (leave empty if open)"
                    onAccepted: hiddenGo.clicked()
                }
                IconButton {
                    id: hiddenGo
                    glyph: "\uf0c1"
                    label: "Connect"
                    tint: Theme.accent
                    onClicked: {
                        if (hiddenSsid.text.trim() === "") return
                        NetworkService.connect(hiddenSsid.text.trim(), hiddenPass.text, true)
                        hiddenPass.clear()
                        page.hiddenOpen = false
                    }
                }
            }
        }

        Text {
            visible: NetworkService.available && SystemService.wifiOn
                && !NetworkService.scanning && NetworkService.networks.length === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "No networks found. Move closer to an access point, or rescan."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Repeater {
            model: NetworkService.available && SystemService.wifiOn ? NetworkService.networks : []
            delegate: ColumnLayout {
                id: row
                required property var modelData
                readonly property bool busy: NetworkService.busySsid === modelData.ssid
                readonly property bool asking: page.askSsid === modelData.ssid
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "\uf1eb"
                        color: row.modelData.active ? Theme.accent : Theme.muted
                        opacity: 0.35 + 0.65 * row.modelData.signal / 100
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody + 3 }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: row.modelData.ssid
                            color: row.modelData.active ? Theme.accent : Theme.fg
                            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: (row.busy ? "Connecting..."
                                : row.modelData.active ? "Connected"
                                : row.modelData.saved ? "Saved" : "Available")
                                + "  ·  " + (row.modelData.secure ? row.modelData.security : "Open")
                                + "  ·  " + page.signalLabel(row.modelData.signal)
                                + " " + row.modelData.signal + "%"
                            color: Theme.muted
                            font { family: Theme.fontMono; pixelSize: 10 }
                        }
                    }

                    IconButton {
                        visible: !row.busy && !row.modelData.active
                        glyph: "\uf0c1"
                        label: "Connect"
                        tint: Theme.fg
                        onClicked: {
                            // A saved or open network needs no password.
                            if (row.modelData.saved || !row.modelData.secure)
                                NetworkService.connect(row.modelData.ssid, "", false)
                            else
                                page.askSsid = row.asking ? "" : row.modelData.ssid
                        }
                    }
                    IconButton {
                        visible: !row.busy && row.modelData.active
                        glyph: "\uf127"
                        label: "Disconnect"
                        tint: Theme.fg
                        onClicked: NetworkService.disconnect(row.modelData.ssid)
                    }
                    IconButton {
                        visible: !row.busy && row.modelData.saved
                        glyph: "\uf1f8"
                        label: "Forget"
                        tint: Theme.muted
                        onClicked: NetworkService.forget(row.modelData.ssid)
                    }
                }

                // Password row for a new secured network.
                RowLayout {
                    visible: row.asking
                    Layout.fillWidth: true
                    Layout.leftMargin: 26
                    spacing: 6
                    LineEdit {
                        id: passEdit
                        Layout.fillWidth: true
                        password: true
                        placeholder: "Password for " + row.modelData.ssid
                        onAccepted: page.tryConnect(row.modelData.ssid, passEdit)
                        onVisibleChanged: if (visible) focusInput()
                    }
                    IconButton {
                        glyph: "\uf00c"
                        label: "Join"
                        tint: Theme.accent
                        onClicked: page.tryConnect(row.modelData.ssid, passEdit)
                    }
                }
            }
        }

        Text {
            visible: NetworkService.message !== ""
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: NetworkService.message
            color: NetworkService.failedSsid !== "" ? Theme.danger : Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        Text {
            visible: NetworkService.available
            Layout.fillWidth: true
            Layout.topMargin: Theme.unit
            wrapMode: Text.WordWrap
            text: "Passwords go straight to NetworkManager, which stores them. Enterprise (802.1X) networks and captive-portal sign-in pages are not handled here; use nmtui or your browser for those."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
    }
}
