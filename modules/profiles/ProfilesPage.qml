import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.core
import qs.services
import qs.components

// Theme presets and workspace profiles. Nothing switches automatically.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true
    property bool withLayout: true
    property bool withWallpapers: false
    property string pfpTarget: "Default"
    readonly property var pfpOptions: [{ key: "Default", label: "Default" }].concat(
        ProfileState.profiles.map(function(p) { return { key: p.name, label: p.name } }))

    component Label: Text {
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        Label { text: "PROFILE PICTURE"; Layout.topMargin: Theme.unit }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.unit * 3

            Item {
                Layout.preferredWidth: 58
                Layout.preferredHeight: 58
                Layout.alignment: Qt.AlignVCenter

                MaterialShape {
                    anchors.fill: parent
                    shape: "cookie9"
                    color: Theme.accentFill
                    visible: avatar.status !== Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    text: (Quickshell.env("USER") || "user").charAt(0).toUpperCase()
                    color: Theme.accent
                    font { family: Theme.fontUi; pixelSize: Theme.sizeHeading + 4; weight: Font.DemiBold }
                }
                RoundedImage {
                    id: avatar
                    anchors.fill: parent
                    radius: width / 2
                    decodeWidth: 160
                    asynchronous: true
                    cache: false
                    visible: status === Image.Ready
                    source: ProfileState.avatarSource
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.unit

                SettingsChoice {
                    Layout.fillWidth: true
                    options: page.pfpOptions
                    current: page.pfpTarget
                    onPicked: function(key) { page.pfpTarget = key }
                }
                RowLayout {
                    spacing: 6
                    IconButton {
                        glyph: "\uf03e"
                        label: ProfileState.pfpFor(page.pfpTarget) ? "Replace pfp" : "Add pfp"
                        tint: Theme.fg
                        onClicked: ProfileState.choosePfp(page.pfpTarget)
                    }
                    IconButton {
                        visible: ProfileState.pfpFor(page.pfpTarget) !== ""
                        glyph: "\uf1f8"
                        label: "Remove pfp"
                        tint: Theme.muted
                        onClicked: ProfileState.removePfp(page.pfpTarget)
                    }
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "Shown on the lock screen and dashboard when this profile is active."
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
            }
        }

        Label { text: "THEME PRESETS"; Layout.topMargin: Theme.unit * 2 }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: ProfileState.presets
                delegate: IconButton {
                    required property var modelData
                    glyph: "\uf53f"
                    label: modelData.label
                    tint: modelData.tokens.accent
                    onClicked: ProfileState.applyPreset(modelData.key)
                }
            }
        }

        Label { text: "SAVE CURRENT LOOK AS A PROFILE"; Layout.topMargin: Theme.unit * 2 }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            radius: Theme.radiusS
            color: Qt.rgba(0, 0, 0, 0.25)
            border { width: 1; color: Theme.borderSubtle }
            TextInput {
                id: nameInput
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                maximumLength: 40
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                onAccepted: ProfileState.saveCurrent(text, page.withLayout, page.withWallpapers)
                Text {
                    visible: !nameInput.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Profile name (Work, Gaming, ...)"
                    color: Theme.muted
                    font: nameInput.font
                }
            }
        }
        SettingsToggle {
            Layout.fillWidth: true
            label: "Include widget layout"
            detail: "Desktop widgets of every monitor"
            checked: page.withLayout
            onToggled: page.withLayout = !page.withLayout
        }
        SettingsToggle {
            Layout.fillWidth: true
            label: "Include wallpapers"
            detail: "Restores them with wp-picker"
            checked: page.withWallpapers
            onToggled: page.withWallpapers = !page.withWallpapers
        }
        RowLayout {
            spacing: 6
            IconButton { glyph: "\uf0c7"; label: "Save profile"; tint: Theme.fg
                onClicked: ProfileState.saveCurrent(nameInput.text, page.withLayout, page.withWallpapers) }
            IconButton { glyph: "\uf56f"; label: "Import file"; tint: Theme.fg
                onClicked: ProfileState.importFromFile() }
        }

        Label { text: "PROFILES"; Layout.topMargin: Theme.unit * 2 }
        Text {
            visible: ProfileState.profiles.length === 0
            text: "No profiles yet."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        Repeater {
            model: ProfileState.profiles
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 6
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: modelData.name + (modelData.name === ProfileState.active ? "  (active)" : "")
                    color: modelData.name === ProfileState.active ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                IconButton {
                    glyph: "\uf03e"
                    tint: modelData.pfp ? Theme.accent : Theme.muted
                    selected: page.pfpTarget === modelData.name
                    accessibleName: "Choose profile picture for " + modelData.name
                    onClicked: page.pfpTarget = modelData.name
                }
                IconButton { glyph: "\uf00c"; label: "Apply"; tint: Theme.fg; onClicked: ProfileState.apply(modelData.name) }
                IconButton { glyph: "\uf56e"; label: "Export"; tint: Theme.fg; onClicked: ProfileState.exportProfile(modelData.name) }
                IconButton {
                    glyph: "\uf1f8"; label: "Delete"; tint: Theme.muted
                    onClicked: {
                        ProfileState.remove(modelData.name)
                        if (page.pfpTarget === modelData.name) page.pfpTarget = "Default"
                    }
                }
            }
        }

        Text {
            visible: ProfileState.message !== ""
            Layout.fillWidth: true
            Layout.topMargin: Theme.unit
            wrapMode: Text.WrapAnywhere
            text: ProfileState.message
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            text: "Import reads " + ProfileState.importPath + ". Export writes " + ProfileState.exportPath + "."
            color: Theme.muted
            font { family: Theme.fontMono; pixelSize: 10 }
        }
    }
}
