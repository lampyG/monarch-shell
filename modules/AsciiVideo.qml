import QtQuick
import QtMultimedia

Item {
    id: root
    property string path: ""
    property bool contain: false
    readonly property bool ready: player.position > 0

    MediaPlayer {
        id: player
        source: root.path ? "file://" + root.path.split("/").map(encodeURIComponent).join("/") : ""
        videoOutput: screen
        loops: MediaPlayer.Infinite
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.LoadedMedia) {
                console.log("monarch-shell: ascii video playing:", root.path)
                play()
            }
        }
        onErrorOccurred: function(error, message) {
            console.warn("monarch-shell: ascii video error:", message)
        }
    }

    VideoOutput {
        id: screen
        anchors.fill: parent
        fillMode: root.contain ? VideoOutput.PreserveAspectFit : VideoOutput.PreserveAspectCrop
    }

    onPathChanged: if (path) player.play()
}
