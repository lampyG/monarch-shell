import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.core
import qs.surfaces
import qs.theme
import qs.modules
import qs.modules.overview
import qs.lock as LockUi

// One coherent shell per monitor: a wraparound frame with up to eight surfaces
// that melt out of it. This file only wires modules together.
Scope {
    id: shell

    // Keep the daemon registration across hot reloads. Notifications are
    // tracked so they show up in the notifications popup; if another daemon
    // already owns the D-Bus name this simply yields an empty list.
    // One application-wide Escape handler for surfaces that have no focused
    // input of their own (quick, notifications, top bar, toast, settings).
    // Editors and the wallpaper search keep their local handlers because they
    // have contextual first steps (close browser, clear search).
    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: {
            var o = OverlayManager.activeOverlay
            return o === "quick" || o === "notifications" || o === "top"
                || o === "launcher" || o === "toast" || o === "settings"
        }
        onActivated: OverlayManager.dismiss()
    }

    NotificationServer {
        id: notificationServer
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        onNotification: function(notification) {
            notification.tracked = true
            ShellState.showToast(notification)
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData
            // Pinned popups are shared state but only show on the focused
            // monitor. Hover reveal and a stretched top bar stay per screen.
            readonly property bool focusedHere: FocusState.isFocused(modelData)

            SurfaceField {
                id: surfaceField
                screen: modelData

                surfaces: [
                    PopupSurface {
                        id: topSurface
                        popupId: "top"
                        stretchable: true
                        hoverWidth: 420
                        contentFadeStart: 0.3
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: perScreen.focusedHere && ShellState.topOpen
                        onActivated: ShellState.toggle("top")
                        onCloseRequested: ShellState.hide("top")

                        TopBar {
                            screen: modelData
                            barWindow: surfaceField
                            reveal: topSurface.contentShowing
                        }
                    },
                    PopupSurface {
                        id: sideSurface
                        popupId: "side"
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: perScreen.focusedHere && ShellState.sideOpen
                        onActivated: ShellState.toggle("side")
                        onCloseRequested: ShellState.hide("side")

                        SidePanel {
                            screen: modelData
                            active: sideSurface.open
                            reveal: sideSurface.contentShowing
                        }
                    },
                    PopupSurface {
                        id: quickSurface
                        popupId: "quick"
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: perScreen.focusedHere && ShellState.quickOpen
                        onActivated: ShellState.toggle("quick")
                        onCloseRequested: ShellState.hide("quick")

                        QuickPanel {
                            screen: modelData
                            reveal: quickSurface.contentShowing
                        }
                    },
                    PopupSurface {
                        id: launcherSurface
                        popupId: "launcher"
                        contentFadeStart: 0.3
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: perScreen.focusedHere && ShellState.launcherOpen
                        onActivated: ShellState.toggle("launcher")
                        onCloseRequested: ShellState.hide("launcher")

                        Launcher {
                            active: launcherSurface.open
                            reveal: launcherSurface.contentShowing
                            onCloseRequested: launcherSurface.requestClose()
                            onLockRequested: shell.lockScreen()
                        }
                    },
                    PopupSurface {
                            id: notificationsSurface
                            popupId: "notifications"
                            glassBackdrop: surfaceField.screenCapture
                            requestedOpen: perScreen.focusedHere && ShellState.notificationsOpen
                            onActivated: ShellState.toggle("notifications")
                            onCloseRequested: ShellState.hide("notifications")

                            Notifications {
                                server: notificationServer
                                reveal: notificationsSurface.contentShowing
                            }
                        }
                ]
            }

            // Small transient banner for incoming notifications (focused monitor).
            NotificationToast { screenInfo: modelData }

            // Standalone settings app; a separate window, not a fourth surface.
            SettingsWindow { targetScreen: modelData }

            WorkspaceOverview { screenInfo: modelData }

            FrameReserve {
                screenInfo: modelData
                extra: topSurface.forcePinned ? Math.max(0, PopupConfig.get("top", "across") - Theme.frameThickness) : 0
                extraEdge: PopupConfig.get("top", "edge")
            }
            DesktopWidgetLayer { screenInfo: modelData }
            PopupEditor {
                screenInfo: modelData
                isPrimary: FocusState.isPrimary(modelData)
            }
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
