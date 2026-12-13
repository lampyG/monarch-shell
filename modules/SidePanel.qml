import QtQuick
import Quickshell
import qs.theme
import qs.core
import qs.services

// Left surface: vertical wallpaper scroller for the shell's Wallpapers folder.
// The item nearest the centre is larger and brighter, neighbours shrink and
// darken. Click applies it to this monitor. Search and colour swatches filter
// the list; the list wraps around so scrolling never hits an end.
Item {
    id: panel
    required property var screen
    property bool active: false
    anchors.fill: parent

    readonly property string monitor: panel.screen.name || ""
    readonly property real itemHeight: 168
    readonly property real itemStep: itemHeight + 8   // height + spacing
    readonly property int loopRepetitions: 3
    property var loopValues: []
    property bool scrollAnimating: false

    onActiveChanged: {
        if (active) {
            Qt.callLater(panel.centerOnCurrent)
            searchInput.forceActiveFocus()
        }
    }

    function isVideo(path) { return /\.(mp4|mkv|webm|mov|avi|gif)$/i.test(path) }

    // Build a valid file:// URL: percent-encode each path component
    // (spaces, [], (), non-ASCII, #, ?, %, ...) while preserving slashes.
    function fileUrl(path) {
        if (!path) return ""
        var pieces = String(path).split("/")
        for (var i = 0; i < pieces.length; i++)
            pieces[i] = encodeURIComponent(pieces[i])
        return "file://" + pieces.join("/")
    }

    function repeat(values, times) {
        var out = []
        if (!values || !values.length) return out
        for (var k = 0; k < times; k++)
            for (var i = 0; i < values.length; i++) out.push(values[i])
        return out
    }

    // Nearest equivalent index in the middle copy, so wrapping is invisible.
    function middleIndexFor(sourceIndex) {
        var len = WallpaperService.files.length
        if (!len) return 0
        var target = len + ((sourceIndex % len) + len) % len
        var current = Math.round(list.centerIndex)
        while (target - current > len / 2) target -= len
        while (current - target > len / 2) target += len
        return target
    }

    function scrollToIndex(index, animate) {
        var y = index * panel.itemStep - (list.height - panel.itemHeight) / 2
        if (!animate || Theme.reduceMotion) {
            panel.scrollAnimating = false
            scrollAnimation.stop()
            list.contentY = y
            panel.wrapContentY()
            panel.ensureVisible()
            return
        }
        panel.scrollAnimating = true
        scrollAnimation.stop()
        scrollAnimation.from = list.contentY
        scrollAnimation.to = y
        scrollAnimation.start()
    }

    function scrollToSource(sourceIndex) {
        panel.scrollToIndex(panel.middleIndexFor(sourceIndex), true)
    }

    function scrollOne(direction) {
        var len = WallpaperService.files.length
        if (!len) return
        var next = panel.sourceIndex(Math.round(list.centerIndex) + direction)
        panel.scrollToSource(next)
    }

    function wrapContentY() {
        var len = WallpaperService.files.length
        var copyHeight = len * panel.itemStep
        if (copyHeight <= 0) return
        if (list.contentY < copyHeight * 0.5) {
            list.contentY += copyHeight
            return
        }
        if (list.contentY > copyHeight * 1.5) list.contentY -= copyHeight
    }

    PropertyAnimation {
        id: scrollAnimation
        target: list
        property: "contentY"
        duration: Theme.reduceMotion ? 0 : Theme.durNormal
        easing.type: Easing.OutCubic
        onFinished: {
            panel.scrollAnimating = false
            panel.wrapContentY()
            panel.ensureVisible()
        }
    }

    function sourceIndex(i) {
        var len = WallpaperService.files.length
        if (!len) return 0
        return ((i % len) + len) % len
    }

    function syncLoop() { panel.loopValues = panel.repeat(WallpaperService.files, panel.loopRepetitions) }

    function centerOnCurrent() {
        var files = WallpaperService.files
        if (!files || !files.length) return
        var cur = WallpaperService.currentFor(panel.monitor)
        var index = files.indexOf(cur)
        if (index < 0) index = 0
        panel.scrollToIndex(files.length + index, false)
    }

    function ensureVisible() {
        var files = WallpaperService.files
        if (!files || !files.length) return
        var start = Math.floor(list.centerIndex) - 3
        var end = Math.ceil(list.centerIndex) + 3
        for (var i = start; i <= end; i++) {
            var source = files[panel.sourceIndex(i)]
            if (panel.isVideo(source)) ThumbnailService.ensure(source)
        }
    }

    ListView {
        id: list
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            bottom: controls.top
            bottomMargin: Theme.unit
        }
        clip: true
        spacing: 8
        snapMode: ListView.SnapOneItem
        interactive: false           // wheel scrolling handled by scrollOne()
        keyNavigationEnabled: false
        model: ScriptModel { values: panel.loopValues }

        // Which cell is at the viewport centre (fractional, for smooth scaling).
        readonly property real centerIndex: (contentY + list.height / 2 - panel.itemHeight / 2) / panel.itemStep
        readonly property int windowIndex: Math.round(centerIndex)

        onContentYChanged: {
            if (!panel.scrollAnimating) panel.wrapContentY()
            panel.ensureVisible()
        }
        onHeightChanged: panel.ensureVisible()

        delegate: Item {
            id: cell
            width: list.width
            height: panel.itemHeight
            required property string modelData
            required property int index

            // Exactly three delegates are active: previous, current, next.
            visible: Math.abs(index - list.windowIndex) <= 1
            readonly property real off: index - list.centerIndex
            readonly property real away: Math.min(Math.abs(off), 2)
            readonly property bool isVideo: panel.isVideo(modelData)
            readonly property bool isCurrent: modelData === WallpaperService.currentFor(panel.monitor)

            scale: Math.max(0.55, 1 - away * 0.16)
            opacity: Math.max(0.5, 1 - away * 0.34)
            z: -away

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusM
                color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.55)
                border.width: cell.isCurrent ? 2 : 1
                border.color: cell.isCurrent ? Theme.accent : Theme.borderSubtle
                clip: true

                Image {
                    id: thumb
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    mipmap: true
                    source: cell.isVideo
                        ? (ThumbnailService.done.indexOf(cell.modelData) >= 0
                            ? panel.fileUrl(ThumbnailService.fileFor(cell.modelData)) : "")
                        : panel.fileUrl(cell.modelData)
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    panel.scrollToSource(panel.sourceIndex(index))
                    WallpaperService.setWallpaper(panel.monitor, modelData)
                }
                onWheel: function(wheel) {
                    if (wheel.angleDelta.y === 0) return
                    // One physical scroll tick = one wallpaper; never free-scroll.
                    panel.scrollOne(wheel.angleDelta.y < 0 ? 1 : -1)
                    wheel.accepted = true
                }
            }
        }
    }

    Text {
        anchors {
            horizontalCenter: parent.horizontalCenter
            top: parent.top
            topMargin: Theme.unit * 4
        }
        width: parent.width - Theme.unit * 6
        visible: WallpaperService.files.length === 0
        text: "No wallpapers found in\n" + WallpaperService.folder
        color: Theme.muted
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
    }

    Column {
        id: controls
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.unit * 2
        }
        spacing: Theme.unit * 2

        Rectangle {
            width: parent.width
            height: 40
            radius: Theme.radiusS
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7)
            border.width: 1
            border.color: Theme.borderSubtle

            Text {
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                text: "\uf002"
                color: Theme.muted
                font { family: Theme.fontIcon; pixelSize: 15 }
            }
            TextInput {
                id: searchInput
                anchors {
                    left: parent.left
                    leftMargin: 32
                    right: parent.right
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                color: Theme.fg
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                onTextChanged: WallpaperService.setSearch(text)
                Keys.onEscapePressed: {
                    if (text) text = ""
                    else ShellState.hide("side")
                }
            }
            Text {
                anchors { left: searchInput.left; verticalCenter: parent.verticalCenter }
                text: "Search wallpapers"
                visible: searchInput.text === ""
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Repeater {
                model: WallpaperService.colors
                delegate: Item {
                    id: swatch
                    width: 26
                    height: 26
                    required property var modelData
                    readonly property bool isAll: modelData.name === ""
                    readonly property bool selected: WallpaperService.colorFilter === modelData.name

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: swatch.isAll ? "transparent" : modelData.color
                        border.width: swatch.isAll ? 1 : (swatch.selected ? 2 : 0)
                        border.color: swatch.isAll
                            ? (swatch.selected ? Theme.accent : Theme.muted) : Theme.fg
                        opacity: swatch.selected || swatch.isAll ? 1 : 0.8
                        Behavior on opacity { NumberAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.setColor(modelData.name)
                    }
                }
            }
        }
    }

    Connections {
        target: WallpaperService
        function onFilesChanged() {
            panel.syncLoop()
            Qt.callLater(panel.centerOnCurrent)
        }
    }
    Component.onCompleted: {
        panel.syncLoop()
        Qt.callLater(panel.centerOnCurrent)
    }
}
