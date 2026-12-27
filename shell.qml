import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.core
import qs.services
import qs.surfaces
import qs.theme
import qs.modules
import qs.modules.overview
import qs.lock as LockUi

// One coherent shell per monitor: a wraparound frame with up to eight surfaces
// that melt out of it. This file only wires modules together.
Scope {
    Component.onCompleted: ProfileState.init()

    id: shell

    // Keep the daemon registration across hot reloads. Notifications are
    // tracked so they show up in the notifications popup; if another daemon
    // already owns the D-Bus name this simply yields an empty list.
    // One application-wide Escape handler for surfaces that have no focused
    // input of their own (quick, notifications, top bar, toast).
    // Editors and the wallpaper search keep their local handlers because they
    // have contextual first steps (close browser, clear search).
    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: {
            var o = OverlayManager.activeOverlay
            return o === "quick" || o === "notifications" || o === "top"
                || o === "dashboard" || o === "launcher" || o === "toast"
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

    // One settings window for the whole session, created only while open.
    LazyLoader {
        active: ShellState.settingsOpen
        SettingsWindow { visible: true }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData
            // Pinned popups are shared state but only show on the focused
            // monitor. Hover reveal and a stretched top bar stay per screen.
            readonly property bool focusedHere: FocusState.isFocused(modelData)

            Connections {
                target: ShellState
                function onCollapseRequested() {
                    if (!ShellState.topOpen) topSurface.hoverOpen = false
                }
            }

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
                        requestedOpen: perScreen.focusedHere
                            && (ShellState.topOpen || ShellState.dashboardOpen)
                        onActivated: ShellState.toggle("top")
                        // Escape closes the dashboard first, then the bar.
                        onCloseRequested: {
                            if (ShellState.dashboardOpen) ShellState.hide("dashboard")
                            else ShellState.hide("top")
                        }

                        // Not stretched: the bar itself grows into the dashboard.
                        // (Stretched, the dashboard hangs from it instead; see
                        // dashboardSurface.)
                        morphed: perScreen.focusedHere && ShellState.dashboardOpen && !topSurface.stretched
                        morphWidth: PopupConfig.bodyWidth("dashboard", topSurface.screenW, topSurface.screenH)
                        morphHeight: PopupConfig.bodyHeight("dashboard", topSurface.screenW, topSurface.screenH)

                        TopBar {
                            screen: modelData
                            barWindow: surfaceField
                            reveal: topSurface.contentShowing
                            opacity: 1 - Math.min(1, topSurface.morphK * 3)
                            visible: topSurface.morphK < 0.34
                        }
                        Dashboard {
                            // Fixed size, so it does not reflow while the bar grows.
                            width: Math.max(0, morphWidth - Theme.unit * 4)
                            height: Math.max(0, morphHeight - Theme.unit * 4)
                            readonly property real morphWidth: topSurface.morphWidth
                            readonly property real morphHeight: topSurface.morphHeight
                            x: (parent.width - width) / 2
                            y: 0
                            opacity: Math.max(0, Math.min(1, (topSurface.morphK - 0.45) * 2.2))
                            visible: topSurface.morphK > 0.4
                            // Rises into place as the bar finishes growing.
                            transform: Translate { y: (1 - Math.max(0, Math.min(1, (topSurface.morphK - 0.45) * 2.2))) * 14 }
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
                        },
                    // Stretched bar: the dashboard pops out of it. It sits tucked
                    // under the bar so the two bodies melt into one shape. Keep this
                    // sixth in the list: surface.frag joins body 5 to the top bar.
                    PopupSurface {
                        id: dashboardSurface
                        popupId: "dashboard"
                        readonly property real tuck: 28
                        edge: PopupConfig.get("top", "edge")
                        centerRatio: topSurface.centerRatio
                        gap: topSurface.gap + topSurface.across - tuck
                        stripEnabled: false
                        glassInset: tuck
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: perScreen.focusedHere && ShellState.dashboardOpen && topSurface.stretched
                        onCloseRequested: ShellState.hide("dashboard")

                        Dashboard {
                            anchors.fill: parent
                            topInset: dashboardSurface.edge === "top" ? dashboardSurface.tuck : 0
                            bottomInset: dashboardSurface.edge === "bottom" ? dashboardSurface.tuck : 0
                        }
                    }
                ]
            }

            // Small transient banner for incoming notifications (focused monitor).
            NotificationToast { screenInfo: modelData }

            WorkspaceOverview { screenInfo: modelData }

            FrameReserve {
                screenInfo: modelData
                extra: topSurface.forcePinned ? Math.max(0, PopupConfig.get("top", "across") - Theme.frameThickness) : 0
                extraEdge: PopupConfig.get("top", "edge")
            }
            DesktopWidgetLayer { screenInfo: modelData }
            WallpaperLayer { screenInfo: modelData }
            OsdPill { screenInfo: modelData }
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
