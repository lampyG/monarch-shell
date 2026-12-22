import QtQuick
import QtMultimedia

Item {
    id: root
    property string path: ""

    MediaPlayer {
        id: player
        source: root.path ? "file://" + root.path : ""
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
        fillMode: VideoOutput.PreserveAspectCrop
    }

    onPathChanged: if (path) player.play()
}
