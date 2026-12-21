import QtQuick
import Quickshell
import qs.theme
import qs.core
import qs.components
import qs.services
import qs.animations
import "../core/Search.js" as Search

// Centre-bottom launcher. Typing ">" enters command mode:
// >wallpaper  >settings  >media  >reload  >lock.
// "=" or a plain maths expression shows a calculator row. Anything else is a
// fuzzy search of desktop entries (recents first), plus a web-search row.
Item {
    id: launcher
    property bool active: false
    property bool reveal: false
    anchors.fill: parent

    signal closeRequested()
    signal lockRequested()

    ListModel { id: commands }

    Component.onCompleted: {
        commands.append({ title: "wallpaper", subtitle: "Open the wallpaper chooser", id: "wallpaper", glyph: "\uf03e" })
        commands.append({ title: "settings", subtitle: "Shell preferences", id: "settings", glyph: "\uf013" })
        commands.append({ title: "media", subtitle: "Playback controls", id: "media", glyph: "\uf04b" })
        commands.append({ title: "reload", subtitle: "Reload this shell", id: "reload", glyph: "\uf021" })
        commands.append({ title: "hyprland control center", subtitle: "Gaps, borders, blur, rounding", id: "settings:5", glyph: "\uf013" })
        commands.append({ title: "config studio", subtitle: "Edit the Hyprland config", id: "settings:6", glyph: "\uf121" })
        commands.append({ title: "profiles", subtitle: "Theme presets and saved profiles", id: "settings:7", glyph: "\uf53f" })
        commands.append({ title: "bluetooth", subtitle: "Devices, pairing, scanning", id: "page:bluetooth", glyph: "\uf293" })
        commands.append({ title: "diagnostics", subtitle: "Versions, services, missing tools", id: "settings:9", glyph: "\uf21e" })
        commands.append({ title: "wi-fi", subtitle: "Networks, passwords, hidden networks", id: "page:wifi", glyph: "\uf1eb" })
        commands.append({ title: "battery and power", subtitle: "Power mode, brightness, night light", id: "page:power", glyph: "\uf240" })
        commands.append({ title: "sound", subtitle: "Output, microphone, devices", id: "page:sound", glyph: "\uf028" })
        commands.append({ title: "clipboard", subtitle: "History, search, paste again", id: "page:clipboard", glyph: "\uf0ea" })
        commands.append({ title: "appearance", subtitle: "Theme and accent", id: "settings:0", glyph: "\uf1fc" })
        commands.append({ title: "overview", subtitle: "Workspace overview", id: "overview", glyph: "\uf009" })
        commands.append({ title: "lock", subtitle: "Lock the session", id: "lock", glyph: "\uf023" })
    }

    property bool commandMode: input.text.indexOf(">") === 0
    property var results: []

    readonly property var recents: Search.sanitizeRecents(Settings.data.launcherRecents)

    function rebuild() {
        var rawQuery = input.text || ""
        var query = rawQuery.trim()
        var out = []

        if (rawQuery.indexOf(">") === 0) {
            var q = query.slice(1).trim()
            var cmds = []
            for (var i = 0; i < commands.count; i++) {
                var c = commands.get(i)
                cmds.push({ title: c.title, subtitle: c.subtitle, key: "cmd:" + c.id, c: c })
            }
            var ranked = q ? Search.rank(cmds, q, [], 40) : cmds
            ranked.forEach(function (r) {
                out.push({ title: r.c.title, subtitle: r.c.subtitle, kind: "command", id: r.c.id, entry: null,
                           iconSource: "", glyph: r.c.glyph || "\uf013" })
            })
        } else {
            var expr = query.indexOf("=") === 0 ? query.slice(1) : query
            var value = expr ? Search.calc(expr) : null
            if (value !== null) {
                var txt = Search.formatNumber(value)
                out.push({ title: "= " + txt, subtitle: "Enter copies the result", kind: "calc", id: txt,
                           entry: null, iconSource: "", glyph: "\uf1ec" })
            }
            var apps = DesktopEntries.applications.values, items = []
            for (var j = 0; j < apps.length; j++)
                items.push({ title: apps[j].name || "", subtitle: apps[j].comment || "",
                             key: apps[j].id || apps[j].name || "", app: apps[j] })
            var list2 = query ? Search.rank(items, query, launcher.recents, 40)
                              : Search.recentsFirst(items, launcher.recents, 40)
            list2.forEach(function (it) {
                out.push({ title: it.title, subtitle: it.subtitle, kind: "app", id: it.key, entry: it.app,
                           iconSource: it.app.icon ? Quickshell.iconPath(it.app.icon, true) : "",
                           glyph: "\uf013" })
            })
            if (query)
                out.push({ title: "Search the web for \"" + query + "\"", subtitle: "Opens your browser", kind: "web",
                           id: query, entry: null, iconSource: "", glyph: "\uf002" })
        }
        launcher.results = out
        list.currentIndex = out.length ? 0 : -1
    }

    function run(index) {
        if (index < 0 || index >= launcher.results.length) return
        var r = launcher.results[index]
        launcher.closeRequested()       // clears requested + hover-open state

        if (r.kind === "app") {
            r.entry.execute()
            Settings.set("launcherRecents", JSON.stringify(Search.pushRecent(launcher.recents, r.id)))
        } else if (r.kind === "calc") {
            Quickshell.execDetached(["wl-copy", r.id])     // silently does nothing without wl-clipboard
        } else if (r.kind === "web") {
            Qt.openUrlExternally(Search.webUrl(r.id))
        } else if (r.id.indexOf("page:") === 0) {
            ShellState.showQuickPage(r.id.slice(5))
        } else if (r.id.indexOf("settings:") === 0) {
            ShellState.settingsSection = parseInt(r.id.slice(9))
            ShellState.show("settings")
        } else if (r.id === "wallpaper") {
            ShellState.show("side")
        } else if (r.id === "settings") {
            ShellState.show("settings")
        } else if (r.id === "media") {
            ShellState.show("quick")
        } else if (r.id === "reload") {
            Quickshell.reload(false)
        } else if (r.id === "overview") {
            ShellState.show("overview")
        } else if (r.id === "lock") {
            launcher.lockRequested()
        }
    }

    onActiveChanged: {
        if (active) {
            input.text = ""
            launcher.rebuild()
            input.forceActiveFocus()
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { if (launcher.active) launcher.rebuild() }
    }

    Column {
        anchors.fill: parent
        anchors.margins: Theme.unit * 3
        spacing: Theme.unit * 2

        Item {
            id: searchBar
            property real riseY: 0
            transform: Translate { y: searchBar.riseY }
            width: parent.width
            height: 42
            MaterialShape {
                anchors.fill: parent
                stretch: true
                shape: "rounded"
                color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.6)
                borderWidth: 1
                borderColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.25)
            }
            Text {
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                text: "\uf002"
                color: Theme.muted
                font { family: Theme.fontIcon; pixelSize: 18 }
            }
            Text {
                anchors { left: parent.left; leftMargin: 38; verticalCenter: parent.verticalCenter }
                text: "Search apps, calculate, or type > for commands"
                visible: input.text.length === 0
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: 16 }
            }
            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 12
                          verticalCenter: parent.verticalCenter }
                color: Theme.fg
                font { family: launcher.commandMode ? Theme.fontMono : Theme.fontUi; pixelSize: 16 }
                onTextChanged: launcher.rebuild()
                Keys.onUpPressed: {
                    if (list.currentIndex > 0) list.currentIndex--
                }
                Keys.onDownPressed: {
                    if (list.currentIndex < launcher.results.length - 1) list.currentIndex++
                }
                Keys.onReturnPressed: launcher.run(list.currentIndex)
                Keys.onEnterPressed: launcher.run(list.currentIndex)
            }
        }

        ListView {
            id: list
            property real riseY: 0
            transform: Translate { y: list.riseY }
            width: parent.width
            height: parent.height - 50
            clip: true
            model: launcher.results
            delegate: Item {
                width: list.width
                height: 44
                required property var modelData
                required property int index

                MaterialShape {
                    anchors.fill: parent
                    stretch: true
                    shape: "rounded"
                    color: index === list.currentIndex
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2)
                        : "transparent"
                }
                // Tonal tile behind the icon; scalloped on the selected row.
                MaterialShape {
                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 32
                    height: 32
                    shape: index === list.currentIndex ? "cookie9" : "circle"
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b,
                                   index === list.currentIndex ? 0.22 : 0.10)
                }
                Item {
                    id: iconBox
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 24
                    height: 24
                    property bool iconFailed: false

                    Image {
                        anchors.fill: parent
                        source: modelData && modelData.iconSource ? modelData.iconSource : ""
                        asynchronous: true
                        mipmap: true
                        fillMode: Image.PreserveAspectFit
                        visible: modelData && modelData.iconSource ? !iconBox.iconFailed : false
                        onStatusChanged: {
                            if (status === Image.Error) iconBox.iconFailed = true
                            else if (status === Image.Ready) iconBox.iconFailed = false
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData && modelData.glyph ? modelData.glyph : "\uf013"
                        visible: !(modelData && modelData.iconSource) || iconBox.iconFailed
                        color: index === list.currentIndex ? Theme.accent : Theme.muted
                        font { family: Theme.fontIcon; pixelSize: 17 }
                    }
                }
                Text {
                    anchors { left: parent.left; leftMargin: 42; verticalCenter: parent.verticalCenter }
                    text: (modelData && modelData.kind === "command" ? "> " : "") + (modelData && modelData.title ? modelData.title : "")
                    color: index === list.currentIndex ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: modelData && modelData.subtitle ? modelData.subtitle : ""
                    elide: Text.ElideRight
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    width: parent.width * 0.45
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: launcher.run(index)
                }
            }
        }
    }

    StaggeredReveal {
        trigger: launcher.reveal
        targets: [searchBar, list]
    }
}
