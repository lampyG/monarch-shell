# nocturne — liquid-surface Quickshell (work in progress)

Built from scratch for CachyOS / Hyprland / Quickshell 0.3.2.
Work lives only here; your live shell in `~/.config/quickshell` is untouched.

Layout: frame around each screen; wallpaper chooser on the **left**, main bar
at the **top**, quick settings at **75%** of the bottom edge, launcher centred
at the bottom.

## Run

```bash
cd ~/qs-shell
./build-shaders.sh
qs -p ~/qs-shell          # launch this shell by path (does not replace your live one)
qs log                     # watch for errors from our files
```

Stop **only this instance**: find its PID with `qs list`, then `kill <pid>`.
Never use `qs kill` while your normal shell is running — it stops every instance.

## Structure

```
shell.qml            entry point (only loads modules)
theme/               Theme.qml, Motion.qml — colors, radii, springs
animations/          Spring.qml, Fade.qml
shaders/             surface.frag — frame + up to 4 bodies in one SDF shader
surfaces/            SurfaceField.qml (per-screen window), Surface.qml, FrameReserve.qml
core/                ShellState.qml (shared state + IPC)
components/          shared visual primitives
modules/             feature panels
```

## Adding a surface

Inside a `SurfaceField`, append another `Surface` to the `surfaces` array
(max four per screen):

```qml
Surface {
    edge: "bottom"          // top | bottom | left | right
    feel: "jelly"           // jelly | soft | snappy
    bodyWidth: 420          // cross-axis size in px
    bodyHeight: 300         // along-axis size in px
    centerRatio: 0.75       // position along the edge
    requestedOpen: ShellState.quickOpen
    Text { text: "Hello"; color: Theme.fg }
}
```

## Tuning the screen border

`Theme.frameThickness` and `Theme.frameRounding` in `theme/Theme.qml` control
the inverted rounded-rectangle frame. The middle is click-through; four
invisible strips reserve `frameThickness` on each edge so windows do not
cover it. Rebuild shaders after editing `*.frag`, then `qs -p ~/qs-shell`
hot-reloads QML automatically.
