# monarch-shell

A Quickshell setup for Hyprland. Each screen gets a thin frame around the edges
with up to eight panels that pop out of it: top bar, wallpaper picker, quick
access, launcher and notifications. There is also a separate Settings window
and an integrated session lock.

## What's included

- Frame: a rounded border around the screen. Thickness and corner rounding are
  adjustable. The middle is click-through and four strips reserve space so
  windows don't cover it.
- Top bar: launcher button, Hyprland workspaces (一..九), window title, clock,
  tray, battery percentage, Wi-Fi, volume (scroll the icon to change it) and
  keyboard layout. It auto-hides; hover or call it over IPC.
- Wallpaper panel (left): scroll through wallpapers in the shell's `Wallpapers`
  folder, click one to apply it to that monitor. There's a search field and a
  row of colour swatches that filter by subfolder. Video wallpapers get
  thumbnails via ffmpeg.
- Quick access (bottom right): Wi-Fi, Bluetooth, volume, battery percentage,
  media controls, the shell switches and a button that opens Settings.
- Settings: a standalone window with Appearance, Frame, Desktop and
  Connectivity sections. Open it from the quick panel, `>settings` in the
  launcher, or IPC. Only the card takes input, so the rest of the desktop stays
  clickable. `Esc` or the close button dismisses it.
- Launcher (bottom centre): app search, plus `>` commands — `>wallpaper`,
  `>settings`, `>media`, `>reload`, `>lock`.
- Notifications: a small toast banner shows each incoming notification for a
  few seconds on the monitor you are currently using. Click the banner to open
  the full notification centre (right) with the current notifications, actions
  and a clear button. It uses Quickshell's `NotificationServer`; stop any other
  notification daemon (e.g. mako) so only one owns the D-Bus name.
- Desktop widgets: clock, anime clock, date, media, system and a cava audio
  visualizer (bars, wave or pulse look), placed with an on-screen editor.
  Layout survives restarts.
- Themes: `monarch` (uses Matugen colours when available) and `glass`
  (translucent, with a refraction shader).
- Popups open with a staggered cascade: their sections fade in and slide up one
  after another. The effect is motion-aware and skipped when reduced motion is
  enabled. A jelly squash/stretch spring (Settings → Bounce) adds a subtle
  landing wobble to the morphing surfaces.
- Shared state: `core/FocusState.qml` is the single source for the focused
  monitor, workspace and window title; `core/OverlayManager.qml` is the single
  source for which surface is on top and how Escape/IPC dismisses it. The lock
  screen's layout widget and palette now use the shell's `SystemService` and
  `Matugen` instead of duplicate reads. `docs/` contains the architecture,
  roadmap and known issues.

## Requirements

- Hyprland and Quickshell (developed on 0.3.2 / Qt 6.12)
- Adwaita Sans, JetBrains Mono, JetBrainsMono Nerd Font; fallbacks are fine
- `nmcli` (Wi-Fi), BlueZ (Bluetooth), PipeWire (audio), `hyprctl` (layout switching)
- `grim` for lock screen backgrounds
- `cliphist` and `wl-clipboard` for clipboard history
- Laptop extras, all optional and detected at start-up: `brightnessctl` (screen
  and keyboard backlight), `power-profiles-daemon` (power modes), `hyprsunset`
  (night light), `libnotify` (`notify-send`, for low-battery alerts)
- Optional: `ffmpeg` (video thumbnails and colours), `cava` (audio visualizer
  widget), Matugen (dynamic colours), `qsb` (rebuild shaders)
- Video wallpapers: Qt 6 Multimedia. ASCII mode: Python with OpenCV and NumPy
- `tools/wp-picker` is bundled; run `./install.sh` to put it on your PATH

Three sample wallpapers ship in `Wallpapers/` (one each in `blue/`, `neutral/`
and `green/`). Add your own by creating one subfolder per colour and dropping
the matching files in:

```
Wallpapers/
  red/  orange/  yellow/  green/  blue/
  purple/  pink/  neutral/
```

Files in the root or in other subfolders still show under "All"; picking a
swatch limits the list to that subfolder. Search matches the file path. The
panel calls `wp-picker --set FILE --monitor NAME` to apply a wallpaper and reads
`~/.config/wp-picker/state.json` for the current wallpaper per monitor.
Without `wp-picker` the rest of the shell works, but the wallpaper panel can't
apply anything.

### Wallpapers and transitions

While the shell runs, it draws the wallpaper (image, video or ASCII) on its own
background layer and stops `hyprpaper`, `mpvpaper`, `swaybg`, `swww` and `awww`.
`wp-picker` then only records your choice and runs Matugen.

Choose the transition in Settings → Desktop: Circle (default), Wipe, Diamond,
Blinds, Pixels, Random or None. ASCII mode always uses a matrix rain. With
Circle, a still picture picked in the side panel or the `wp-picker` window first
flies out of it to the centre of the screen.

### Custom Media widget

Add **Custom Media** in widget edit mode, leave edit mode and click **Add
media** (needs `zenity`). Hover it to change the file. Videos play silently.

### Shape widget

Add **Shape** (category Decoration) in widget edit mode and select it to pick the
shape, colour, fill or outline, and motion. Right-click > **Next shape** steps
through them. A shape can hang past the screen edges and be larger than the
screen (drag it there, or type a negative X or Y). Small shapes hide their edit buttons; use right-click or `Del`.

### Widget layers

In widget edit mode, each widget has a **Layer** setting (inspector or
right-click menu): Desktop, Above windows or Above everything. Raised widgets
let all clicks through, so their buttons only work on the Desktop layer.

### Wallpaper picker

`./install.sh` links `tools/wp-picker` into `~/.local/bin/wp-picker` (override
with `BIN_DIR=/some/path ./install.sh`) and sets the picker's default folder to
this checkout's `Wallpapers/`. It is safe to re-run and backs up any existing
binary and wallpaper state. The shell restores wallpapers itself; `--restore`
is only needed for sessions without the shell. In `hyprland.lua`: `hyprland.lua`:

```lua
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-power brightnessUp"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-power brightnessDown"))
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-power kbdCycle"))
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-clipboard show"))
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-sound toggleMicMute"))

hl.on("hyprland.start", function()
    hl.exec_cmd("~/.local/bin/wp-picker --restore")
end)
```

## Install and run

```bash
git clone https://github.com/lampyG/monarch-shell ~/.config/quickshell/monarch-shell
cd ~/.config/quickshell/monarch-shell
./install.sh
qs -c monarch-shell
```

QML hot-reloads on save. You can also run from any path with
`qs -p /path/to/monarch-shell`; IPC calls need the same `-c` or `-p` argument as
the running instance.

To stop only this instance, find its PID with `qs list --all` and kill it.
Avoid `qs kill` if you have other shells running — it stops all of them.

## Keybinds (IPC)

```sh
qs -c monarch-shell ipc call monarch-shell toggleTop
qs -c monarch-shell ipc call monarch-shell toggleDashboard
qs -c monarch-shell ipc call monarch-shell toggleSide
qs -c monarch-shell ipc call monarch-shell toggleQuick
qs -c monarch-shell ipc call monarch-shell toggleLauncher
qs -c monarch-shell ipc call monarch-shell toggleNotifications
qs -c monarch-shell ipc call monarch-shell showNotifications
qs -c monarch-shell ipc call monarch-shell hideNotifications
qs -c monarch-shell ipc call monarch-shell toggleSettings
qs -c monarch-shell ipc call monarch-shell showSettings
qs -c monarch-shell ipc call monarch-shell hideSettings
qs -c monarch-shell ipc call monarch-shell closeAll
qs -c monarch-shell ipc call monarch-shell dismiss          # close topmost overlay
qs -c monarch-shell ipc call monarch-shell closeAllOverlays  # panels + editors
qs -c monarch-shell ipc call wallpapers refresh
qs -c monarch-shell ipc call wallpapers color blue   # "" clears the filter
qs -c monarch-shell ipc call wallpapers search sunset
qs -c monarch-shell ipc call widget-editor toggle   # also: enter save cancel reset
qs -c monarch-shell ipc call widget-editor add clock
qs -c monarch-shell ipc call monarch-power brightnessUp    # also: brightnessDown kbdCycle
qs -c monarch-shell ipc call monarch-power cycleProfile    # also: toggleNightLight toggleAirplane
qs -c monarch-shell ipc call monarch-sound toggleMicMute
qs -c monarch-shell ipc call monarch-clipboard show        # clipboard history page
```

Example for `hyprland.lua`:

```lua
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-shell toggleLauncher"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-shell toggleSide"))
hl.bind("SUPER + ESCAPE", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-shell toggleQuick"))
hl.bind("SUPER + COMMA", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-shell toggleSettings"))
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-shell toggleOverview"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-shell toggleNotifications"))

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c monarch-shell")
end)
```

## Lock screen

The `monarch-ls` session lock is built into the shell. It starts unlocked.
Use `>lock` in the launcher, or call it over IPC:

```sh
qs -c monarch-shell ipc call monarch-ls lock
```

Unlocking always goes through PAM on the lock screen; neither entry point
unlocks the session.

Suggested bind:

```lua
hl.bind("SUPER + L", hl.dsp.exec_cmd("qs -c monarch-shell ipc call monarch-ls lock"))
```

It screenshots each monitor with `grim`, locks the Wayland session and blurs
each screen's own capture. Auth uses `pam/password.conf`. Unlocking removes the
lock surfaces and the temporary images. The lock screen's top strip has
log out, suspend, restart and shut down controls; each needs two clicks.

## Settings

Settings live in `Quickshell.statePath("monarch-shell/settings.json")`, usually
`~/.local/state/quickshell/by-shell/<id>/monarch-shell/settings.json`. Use the
Settings app or edit the file directly; changes are picked up live.

```json
{
  "frameThickness": 12,
  "frameRounding": 34,
  "gap": 38,
  "flare": 46,
  "accent": "#9bb4ff",
  "shellTransparency": 0.0,
  "reduceMotion": false,
  "hideContour": false,
  "materialShapes": true,
  "theme": "monarch",
  "schemaVersion": 1
}
```

| Key | Meaning |
| --- | --- |
| `frameThickness` | Frame width in px, 4–40. Reserved screen space follows it. |
| `frameRounding` | Inner corner rounding in px, 0–120. |
| `gap` | Resting distance of floating panels from the frame, 0–120. |
| `flare` | Strength of the melt-out neck, 0–120. |
| `accent` | Fallback accent (`#rrggbb`) when Matugen colours are unavailable. |
| `shellTransparency` | 0 = opaque, 1 = fully transparent shell backgrounds. Text, contour and widgets stay visible. |
| `reduceMotion` | Disable springs and fades. |
| `hideContour` | Hide the accent line that outlines the frame and popups. |
| `materialShapes` | Morphing Material shapes; `false` uses plain rounded rectangles. |
| `theme` | `monarch` (default) or `glass`. |
| `popupCurve` | Popup motion curve (see Settings → Frame); one shared list with Motion. |
| `popupDuration` | Duration in ms for easing curves, 120–900 (default 380). |
| `bounceStrength` | Jelly squash/stretch amount, 0–2 (0 disables; default 1). |
| `bounceWobble` | How long the jelly jiggles, 0–1 (default 0.5). |
| `bounceSpeed` | Jelly spring speed multiplier, 0.5–2 (default 1). |

Desktop widget layout is stored next to it in `desktop-widgets.json`.

### Matugen colours

`core/Matugen.qml` watches
`${XDG_CACHE_HOME:-~/.cache}/quickshell/matugen-colors.json`. A Matugen template
needs to write `primary`, `secondary`, `surface`, `surfaceContainer`,
`surfaceText`, `variantText`, `error` and `outline` as `#rrggbb`. When the file is
valid it drives the palette; otherwise the built-in palette and `accent` are
used. Frame and panel backgrounds are mixed toward `primary` (24% / 16%) while
text uses the generated colours as-is.

### Glass theme

Translucent dark surfaces with a cyan accent. Each popup runs
`shaders/liquidglass.frag` against a screenshot taken when the popup starts
opening — a live capture would include the glass itself. This needs Wayland
screencopy; without it the translucent fills are used as-is. A Hyprland
`noscreenshare` layer rule on `monarch-shell-surface` keeps the shell out of
captures.

### Compositor blur (optional)

Layer namespace: `monarch-shell-surface`. Syntax depends on your Hyprland
version; check the wiki and run `hyprctl configerrors` after editing:

```lua
hl.layer_rule({
    name = "monarch-shell-blur",
    match = { namespace = "monarch-shell-surface" },
    blur = true,
    ignore_alpha = 0.3,
})
```

On older releases using a plain-text config, the equivalent rules are
`layerrule = blur, monarch-shell-surface` and
`layerrule = ignorealpha 0.3, monarch-shell-surface`.

## Project layout

```
shell.qml        entry point; one SurfaceField + FrameReserve per monitor
install.sh       install the bundled wp-picker onto PATH
tools/           bundled wp-picker (Python/PySide6 wallpaper picker)
theme/           Theme, Motion (design tokens; read Settings)
animations/      Spring, Fade, StaggeredReveal, Jelly
shaders/         surface.frag (frame + up to 8 bodies), liquidglass.frag, roundedimage.frag,
                 reveal.frag and flight.frag (wallpaper transitions) (+ .qsb)
surfaces/        SurfaceField, Surface, FrameReserve
core/            ShellState (IPC), FocusState, Settings, Matugen, WidgetRegistry,
                 DesktopWidgetState, PopupConfig, PopupEditState, Util.js, MotionData.js
services/        WallpaperService, SystemService, ThumbnailService, RecorderService,
                 AudioVisualizerService
components/      IconButton, Pill, VolumeSlider, SettingsToggle, SettingsSlider, Tray, MaterialShape (+ shapes.js), GlassSurface, GlassButton
modules/         TopBar, SidePanel, QuickPanel, SettingsWindow, Launcher, Notifications,
                 desktop widgets + editor
lock/            LockScreen, PowerButton, LangWidget, Theme (qs.lock)
docs/            ARCHITECTURE, ROADMAP, KNOWN_ISSUES, PROGRESS
pam/             password.conf for the session lock
```

After editing a `*.frag`, run `./build-shaders.sh` (needs `qsb`).

### Adding a surface (max eight per monitor)

```qml
Surface {
    edge: "bottom"       // top | bottom | left | right
    feel: "jelly"        // jelly | soft | snappy | fast
    bodyWidth: 420
    bodyHeight: 300
    centerRatio: 0.75    // position along the edge
    requestedOpen: ShellState.quickOpen
    onActivated: ShellState.toggle("quick")
    Text { text: "Hello"; color: Theme.fg }
}
```

### Adding a desktop widget

Create `modules/widgets/MyWidget.qml` (root `Item` with `property bool editMode`),
register it in `modules/widgets/qmldir`, and add an entry to
`core/WidgetRegistry.qml`.

## Known limitations

- Up to eight shader-melted surfaces per monitor (five currently wired).
- Only one notification daemon may own the D-Bus name: stop mako/dunst before
  using the notifications popup.
- Locking is handled by the integrated `monarch-ls` session lock (`>lock` or
  `monarch-ls lock` over IPC).
- A Quickshell built against a different Qt minor version than the system may
  log a warning; rebuild the package if you see crashes.
- Monitor hotplug and keyboard-only flows have had limited testing. Verified on
  a 1080p laptop panel and a 1440p external monitor.

## License

[MIT](LICENSE)
