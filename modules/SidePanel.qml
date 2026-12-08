import QtQuick
import Quickshell
import qs.theme
import qs.services

// Left surface: text-free vertical 3D wallpaper scroller for `wp-picker`.
// Only thumbnails; the item nearest the centre is larger and brighter,
// neighbours shrink and darken. Click applies it to this monitor.
// The list is three copies long; contentY wraps to stay in the middle copy,
// so scrolling never hits an end.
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

    onActiveChanged: if (active) Qt.callLater(panel.centerOnCurrent)

    function isVideo(path) { return /\.(mp4|mkv|webm|mov|avi|gif)$/i.test(path) }

    function repeat(values, times) {
        var out = []
        if (!values || !values.length) return out
        for (var k = 0; k < times; k++)
            for (var i = 0; i < values.length; i++) out.push(values[i])
        return out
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
        list.positionViewAtIndex(files.length + index, ListView.Center)
        panel.ensureVisible()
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
        anchors.fill: parent
        anchors.margins: Theme.unit * 2
        clip: true
        spacing: 8
        snapMode: ListView.SnapOneItem
        model: ScriptModel { values: panel.loopValues }

        // Which cell is at the viewport centre (fractional, for smooth scaling).
        readonly property real centerIndex: (contentY + list.height / 2 - panel.itemHeight / 2) / panel.itemStep

        onContentYChanged: {
            var len = WallpaperService.files.length
            var copyHeight = len * panel.itemStep
            if (copyHeight > 0) {
                if (contentY < copyHeight * 0.5) { contentY = contentY + copyHeight; return }
                if (contentY > copyHeight * 1.5) { contentY = contentY - copyHeight; return }
            }
            panel.ensureVisible()
        }
        onHeightChanged: panel.ensureVisible()

        delegate: Item {
            id: cell
            width: list.width
            height: panel.itemHeight
            required property string modelData
            required property int index

            readonly property real off: index - list.centerIndex
            readonly property real away: Math.min(Math.abs(off), 3)
            readonly property bool isVideo: panel.isVideo(modelData)
            readonly property bool isCurrent: modelData === WallpaperService.currentFor(panel.monitor)

            scale: Math.max(0.55, 1 - away * 0.16)
            opacity: Math.max(0.28, 1 - away * 0.34)
            z: -away

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusS
                color: Qt.rgba(1, 1, 1, 0.05)
                border.width: cell.isCurrent ? 1 : 0
                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.7)

                Image {
                    id: thumb
                    anchors.fill: parent
                    anchors.margins: 1
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    source: cell.isVideo
                        ? (ThumbnailService.done.indexOf(cell.modelData) >= 0
                            ? "file://" + ThumbnailService.fileFor(cell.modelData) : "")
                        : "file://" + cell.modelData
                }

                // Brightness modulation for the 3D falloff (no text on purpose).
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS
                    color: Qt.rgba(0, 0, 0, Math.min(0.55, cell.away * 0.22))
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    list.positionViewAtIndex(panel.sourceIndex(index) + WallpaperService.files.length, ListView.Center)
                    WallpaperService.setWallpaper(panel.monitor, modelData)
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
