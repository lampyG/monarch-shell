import QtQuick
import QtQuick.Layouts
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

    component Label: Text {
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
    }

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        Label { text: "THEME PRESETS" }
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
                IconButton { glyph: "\uf00c"; label: "Apply"; tint: Theme.fg; onClicked: ProfileState.apply(modelData.name) }
                IconButton { glyph: "\uf56e"; label: "Export"; tint: Theme.fg; onClicked: ProfileState.exportProfile(modelData.name) }
                IconButton { glyph: "\uf1f8"; label: "Delete"; tint: Theme.muted; onClicked: ProfileState.remove(modelData.name) }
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
