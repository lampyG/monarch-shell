import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.surfaces
import qs.theme
import qs.modules
import qs.lock as LockUi

// One coherent shell per monitor: a wraparound frame with four surfaces that
// melt out of it. This file only wires modules together.
Scope {
    id: shell

    Variants {
        model: Quickshell.screens

        Scope {
            required property var modelData

            SurfaceField {
                id: surfaceField
                screen: modelData

                surfaces: [
                    Surface {
                        edge: "top"
                        feel: "fast"
                        bodyWidth: Math.min(1200, parent.width - Theme.screenMargin * 2)
                        bodyHeight: Theme.barHeight
                        centerRatio: 0.5
                        gap: Theme.frameThickness   // docked against the frame
                        hoverWidth: 420
                        contentFadeStart: 0.3
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.topOpen
                        onActivated: ShellState.toggle("top")
                        onCloseRequested: ShellState.hide("top")

                        TopBar { screen: modelData; barWindow: surfaceField }
                    },
                    Surface {
                        id: sideSurface
                        edge: "left"
                        feel: "jelly"
                        bodyWidth: 400
                        bodyHeight: Math.min(640, parent.height - 120)
                        centerRatio: 0.5
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.sideOpen
                        onActivated: ShellState.toggle("side")
                        onCloseRequested: ShellState.hide("side")

                        SidePanel { screen: modelData; active: sideSurface.open }
                    },
                    Surface {
                        edge: "bottom"
                        feel: "jelly"
                        bodyWidth: 440
                        bodyHeight: 410
                        centerRatio: 0.75
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.quickOpen
                        onActivated: ShellState.toggle("quick")
                        onCloseRequested: ShellState.hide("quick")

                        QuickPanel { screen: modelData }
                    },
                    Surface {
                        id: launcherSurface
                        edge: "bottom"
                        feel: "fast"
                        bodyWidth: 600
                        bodyHeight: 440
                        centerRatio: 0.5
                        contentFadeStart: 0.3
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.launcherOpen
                        onActivated: ShellState.toggle("launcher")
                        onCloseRequested: ShellState.hide("launcher")

                        Launcher {
                            active: launcherSurface.open
                            onCloseRequested: launcherSurface.requestClose()
                        }
                    }
                ]
            }

            // Standalone settings app; a separate window, not a fourth surface.
            SettingsWindow { targetScreen: modelData }

            FrameReserve { screenInfo: modelData }
            DesktopWidgetLayer { screenInfo: modelData }
        }
    }

    // monarch-ls: session lock integrated into the main shell. Visual content
    // lives under lock/ and is imported as qs.lock to avoid Theme collisions.
    readonly property string shotDir: Quickshell.env("XDG_RUNTIME_DIR") || ""

    function shotPath(name) { return shotDir + "/monarch-ls-" + name + ".ppm" }

    function lockScreen() {
        if (sessionLock.locked || capture.running) return
        var command = ["sh", "-c",
            'umask 077; dir=$1; shift; for o in "$@"; do '
            + 'f="$dir/monarch-ls-$o.ppm"; rm -f "$f"; '
            + 'grim -t ppm -o "$o" "$f" & done; wait',
            "sh", shotDir]
        for (var i = 0; i < Quickshell.screens.length; i++)
            command.push(Quickshell.screens[i].name)
        capture.command = command
        giveUp.restart()
        capture.running = true
    }

    function engageLock() {
        giveUp.stop()
        sessionLock.locked = true
    }

    function releaseLock() {
        sessionLock.locked = false
        Quickshell.execDetached(["sh", "-c",
            'rm -f "$1"/monarch-ls-*.ppm', "sh", shotDir])
    }

    Process {
        id: capture
        onExited: shell.engageLock()
    }

    Timer {
        id: giveUp
        interval: 1500
        onTriggered: {
            capture.running = false
            shell.engageLock()
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: false

        WlSessionLockSurface {
            id: lockSurface
            color: LockUi.Theme.bg

            LockUi.LockScreen {
                anchors.fill: parent
                shot: lockSurface.screen
                    ? "file://" + shell.shotPath(lockSurface.screen.name) : ""
                onUnlocked: shell.releaseLock()
            }
        }
    }

    IpcHandler {
        target: "monarch-ls"
        function lock() { shell.lockScreen() }
    }
}
