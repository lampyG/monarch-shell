# monarch-shell

A liquid-surface desktop shell for [Quickshell](https://quickshell.org) on
Hyprland. A rounded frame wraps each screen, and four panels melt out of it and
snap free, all drawn by a single SDF shader.

**Art direction — "Monarch Frame."** Calm, precise late night. Fallback palette:
deep-ink `#0b0e17`, surface `#151b2c`, text `#e8eaf2`, muted `#9299b4`, iris
accent `#9bb4ff`. Adwaita Sans for UI, JetBrains Mono for data, Nerd Font
icons. 8–34 px radii, short springs (jelly / soft / snappy / fast). Honors
`reduceMotion`.

## Features

Per monitor:

- **Frame** — inverted rounded rectangle around the screen. Thickness and
  rounding are adjustable; the middle is click-through; four invisible strips
  reserve the frame width so windows never cover it.
- **Top bar** (auto-hide, hover or IPC) — launcher button, Hyprland workspaces
  (一..九), window title, clock, status-notifier tray, Wi-Fi, volume (scroll the
  icon to change it), keyboard layout.
- **Left panel** — infinite 3D wallpaper scroller for
  [`wp-picker`](#dependencies); one scroll tick = one wallpaper, click applies
  it to this monitor. Video wallpapers get lazily extracted thumbnails.
- **Bottom right (75%)** — quick settings: Wi-Fi, volume, MPRIS media, frame
  thickness / rounding / transparency, theme, contour, reduced motion.
- **Bottom centre (50%)** — launcher: app search (name prefix first); type `>` for
  commands (`>wallpaper`, `>settings`, `>media`, `>reload`, `>lock`).
- **Desktop widgets** — clock, anime clock, date, media, system; placed with an
  on-screen editor (drag, resize, nudge with arrows, copy, per-widget
  background toggle). Layout persists across restarts.
- **Material shapes** — buttons, workspace pills, the keyboard-layout badge,
  launcher rows and icon tiles, tray icons, the volume-slider handle and desktop
  widget backgrounds are drawn as Material 3 shapes (circle, cookie, flower,
  sunny, clover, ...) that morph on hover, press and selection. In widget Edit
  Mode the star button cycles a widget's background shape. Set
  `"materialShapes": false` in settings to fall back to plain rounded rectangles.
- **Themes** — `monarch` (Matugen-aware) and `glass` (translucent, with an
  optional refraction shader).

## Requirements

- Hyprland and [Quickshell](https://quickshell.org) (developed on 0.3.2 / Qt 6.12)
- Fonts: Adwaita Sans, JetBrains Mono, JetBrainsMono Nerd Font (fallbacks are safe)
- `nmcli` (Wi-Fi), PipeWire (audio), `hyprctl` (layout switching)
- `grim` (per-monitor screenshots for the lock screen background)
- Optional: `ffmpeg` (video wallpaper thumbnails), `hyprlock` (`>lock`),
  [`wp-picker`](#dependencies) (wallpaper panel), Matugen (dynamic colours),
  `qsb` from Qt shader tools (only to rebuild shaders)

### Dependencies

The wallpaper panel shells out to `wp-picker --set FILE --monitor NAME` and reads
`~/.config/wp-picker/state.json`. Wallpapers are scanned from the `folder` in
that file, defaulting to `~/Wallpapers`. Without `wp-picker` the rest of the
shell works; the wallpaper panel just can't apply anything.

## Install and run

```bash
git clone https://github.com/lampyG/monarch-shell ~/.config/quickshell/monarch-shell
qs -c monarch-shell            # launch; QML hot-reloads on save
```

Or run from anywhere with `qs -p /path/to/monarch-shell`. IPC calls must use
the same `-c` / `-p` argument as the running instance.

Stop only this instance (don't use `qs kill` if other shells are running — it
stops every instance):

```bash
qs list --all                  # find the PID for monarch-shell/shell.qml
kill <pid>
```

## Keybinds (IPC)

```sh
qs -c monarch-shell ipc call monarch-shell toggleTop
qs -c monarch-shell ipc call monarch-shell toggleSide
qs -c monarch-shell ipc call monarch-shell toggleQuick
qs -c monarch-shell ipc call monarch-shell toggleLauncher
qs -c monarch-shell ipc call monarch-shell closeAll
qs -c monarch-shell ipc call wallpapers refresh
qs -c monarch-shell ipc call widget-editor toggle   # also: enter save cancel reset
qs -c monarch-shell ipc call widget-editor add clock
```

`hyprland.conf` example:

```ini
bind = SUPER, SPACE, exec, qs -c monarch-shell ipc call monarch-shell toggleLauncher
bind = SUPER, W,     exec, qs -c monarch-shell ipc call monarch-shell toggleSide
bind = SUPER, ESCAPE, exec, qs -c monarch-shell ipc call monarch-shell toggleQuick
exec-once = qs -c monarch-shell
```

## Lock screen

The session lock from `monarch-ls` is merged into this shell. It starts
unlocked; lock it with:

```sh
qs -c monarch-shell ipc call monarch-ls lock
```

Suggested Hyprland bind:

```ini
bind = SUPER, L, exec, qs -c monarch-shell ipc call monarch-ls lock
```

It screenshots every monitor with `grim`, locks the Wayland session, and blurs
each screen's own capture. PAM auth uses `pam/password.conf`; successful unlock
releases all lock surfaces and deletes the temporary images.

## Settings

Stored in `Quickshell.statePath("monarch-shell/settings.json")` (usually
`~/.local/state/quickshell/by-shell/<id>/monarch-shell/settings.json`). Edit via
the quick panel, or by hand — changes are picked up live.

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
| `shellTransparency` | 0 = opaque, 1 = fully transparent shell backgrounds. Text, accent contour and widgets are preserved. |
| `reduceMotion` | Disable springs and fades. |
| `hideContour` | Hide the inner accent contour even with no popup open (it always hides while a popup is open). |
| `materialShapes` | Draw UI elements as morphing Material shapes; `false` uses plain rounded rectangles. |
| `theme` | `monarch` (default) or `glass`. |

Desktop widget layout lives next to it in `desktop-widgets.json`.

### Matugen colours

`core/Matugen.qml` watches `${XDG_CACHE_HOME:-~/.cache}/quickshell/matugen-colors.json`.
Generate it with a Matugen template that writes these keys: `primary`,
`secondary`, `surface`, `surfaceContainer`, `surfaceText`, `variantText`,
`error`, `outline` (all `#rrggbb`). When valid, it drives the palette; otherwise
the built-in palette and `accent` setting are used. The frame and panel
backgrounds are subtly mixed toward `primary` (24% / 16%) so they relate to the
accent while keeping text readable; text roles use the exact generated colors.

### Glass theme

Translucent dark-navy surfaces with a cyan accent. Each popup runs
`shaders/liquidglass.frag` (refraction, chromatic fringes, blur, specular rim)
against a frozen screenshot taken when the first popup starts opening — a live
capture would include the glass itself and smear. This needs Wayland
screencopy; without it the translucent fills are used as-is. A Hyprland
`noscreenshare` layer rule on `monarch-shell-surface` keeps the shell out of
captures entirely.

### Optional compositor blur

Layer namespace: `monarch-shell-surface`. Layer-rule syntax depends on your
Hyprland version; check the Hyprland wiki and run `hyprctl configerrors` after
editing. Older releases:

```ini
layerrule = blur, monarch-shell-surface
layerrule = ignorealpha 0.3, monarch-shell-surface
```

## Project layout

```
shell.qml        entry point; one SurfaceField + FrameReserve per monitor
theme/           Theme, Motion (design tokens; read Settings)
animations/      Spring, Fade
shaders/         surface.frag (frame + up to 4 bodies), liquidglass.frag (+ baked .qsb)
surfaces/        SurfaceField, Surface, FrameReserve
core/            ShellState (IPC), Settings, Matugen, WidgetRegistry, DesktopWidgetState
services/        WallpaperService, SystemService, ThumbnailService
components/      IconButton, Pill, VolumeSlider, Tray, MaterialShape (+ shapes.js), GlassSurface, GlassButton, ...
modules/         TopBar, SidePanel, QuickPanel, Launcher, desktop widgets + editor
lock/            LockScreen, PowerButton, LangWidget, Theme (qs.lock)
pam/             password.conf for the integrated session lock
```

After editing a `*.frag`, run `./build-shaders.sh` (needs `qsb`).

### Adding a surface (max four per monitor)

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

- Max four surfaces per monitor (shader limit).
- No notifications or lock screen; `>lock` runs `hyprlock`.
- Quickshell built against a different Qt minor version than the system's may
  log a warning; rebuild the package if you see crashes.
- Monitor hotplug and exhaustive keyboard-driven flows have had limited testing.
  Verified on eDP-1 1920×1080 and HDMI-A-1 2560×1440.

## License

[MIT](LICENSE)
