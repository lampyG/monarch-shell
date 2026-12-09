# monarch-shell — liquid-surface Quickshell

Built from scratch for CachyOS / Hyprland / Quickshell 0.3.2.
Work lives only here; your live shell in `~/.config/quickshell` is untouched,
and no Hyprland config is edited by this project.

**Art direction — "Monarch Frame."** Mood: calm, precise late night. Palette:
deep-ink `#0b0e17`, surface `#151b2c`, text `#e8eaf2`, muted `#9299b4`,
iris accent `#9bb4ff`. Type: Adwaita Sans UI + JetBrains Mono data; Nerd Font
icons. Language: 8–34px radii, one floating layer, quiet inner-edge accent,
short springs. Motion: jelly / soft / snappy / fast presets; every morph driven
by one `t`. Honors `reduceMotion`.

## Layout per monitor

- **Frame** — inverted rounded rectangle around the whole screen, drawn in the
  same shader as the panels; `thickness`/`rounding` (`frameThickness` /
  `frameRounding`) adjustable; corners filled; middle click-through; four
  invisible strips reserve `frameThickness` on each edge.
- **Top** — auto-hide bar, docked flush at the top: workspaces (一..九) for
  this monitor, window title, status-notifier tray, Wi-Fi, volume, keyboard
  layout, clock; clicks and wheel supported.
- **Left** — `wp-picker` side panel: text-free vertical **infinite 3D thumbnail
  scroller**, original-resolution images, lazy ffmpeg video frames, per-monitor
  apply, current pick centered; applies `wp-picker --set <file> --monitor <name>`.
- **Bottom @75%** — quick access panel per monitor: Wi-Fi, volume + mute,
  MPRIS media, frame `thickness` + `rounding`, reduce motion.
- **Bottom @50%** — launcher: instant search over installed apps; type `>` for
  commands; keyboard nav; Escape closes.
  Commands: `>wallpaper`, `>settings`, `>media`, `>reload`, `>lock`.

Max four morphing bodies per monitor.

## Build and run

```bash
cd ~/monarch-shell
./build-shaders.sh        # bake shaders/*.frag -> *.frag.qsb with qsb --qt6
qs -p ~/monarch-shell          # launch; hot reloads QML on save
```

Rebuild shaders after editing `*.frag`. Stop **only this instance**:

```bash
qs list --all             # find our PID under /home/loker/monarch-shell/shell.qml
kill <pid>
```

Never use `qs kill` while your normal shell runs — it stops *every* instance.

## IPC (compositor keybinds)

```sh
qs -p ~/monarch-shell ipc call monarch-shell toggleTop
qs -p ~/monarch-shell ipc call monarch-shell toggleSide
qs -p ~/monarch-shell ipc call monarch-shell toggleQuick
qs -p ~/monarch-shell ipc call monarch-shell toggleLauncher
qs -p ~/monarch-shell ipc call monarch-shell closeAll
qs -p ~/monarch-shell ipc call wallpapers refresh
```

Hyprland (Lua) example, not applied for you:

```lua
local qs = "qs -p /home/loker/monarch-shell"
hl.bind(mainMod .. " + SPACE",  hl.dsp.exec_cmd(qs .. " ipc call monarch-shell toggleLauncher"))
hl.bind(mainMod .. " + D",      hl.dsp.exec_cmd(qs .. " ipc call monarch-shell toggleLauncher"))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(qs .. " ipc call monarch-shell toggleSide"))
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd(qs .. " ipc call monarch-shell toggleQuick"))

-- autostart instead of your other shell: hl.exec_cmd(qs)
```

## Settings

Persisted JSON: `Quickshell.statePath("monarch-shell/settings.json")`
(usually `~/.local/state/quickshell/by-shell/<id>/monarch-shell/settings.json`).
Edit through the quick panel, or from QML `Settings.set("frameThickness", 14)`.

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
  "schemaVersion": 1
}
```

- `frameThickness` — px width of the frame, 4..40; reservation follows it.
- `frameRounding` — px inner corner rounding, 0..120.
- `gap` — resting distance of floating panels from the frame.
- `flare` — strength of the melt-out neck.
- `accent` — fallback accent when Matugen colors aren’t available.
- `shellTransparency` — `0.0..1.0`, `0` unchanged opaque shell / `1` fully
  transparent shell backgrounds; frame + body + active Glass backdrop scaled;
  text, accent contour + widgets preserved. Slider in Quick Panel.
- `theme` — `"monarch"` (default) or `"glass"`. Glass is a second persisted
  theme: translucent dark-navy surfaces, cyan accent, softer borders; matching
  Hyprland blur rule `monarch-shell-blur` targets `monarch-shell-surface`.
  On supported Hyprland/Screencopy setups, each popup runs `liquidglass.frag`
  against a live full-screen backdrop: rounded-rim refraction, chromatic
  fringes, blur, specular highlights + tint. Compositor blur + readable
  translucency are the fallback when screencopy isn’t available.
  The backdrop is a *frozen* still taken when the first popup starts opening
  (screencopy includes our own layer, so a live capture makes the glass sample
  itself and smear/oversaturate). Optional: a Hyprland `noscreenshare` layer
  rule on `monarch-shell-surface` keeps the shell out of captures entirely.
- `reduceMotion`.
- `hideContour` — hide the inner accent contour even when no popups are open;
  contour also hides automatically while any popup is open.

### Matugen colors
`core/Matugen.qml` reactively reads
`${XDG_CACHE_HOME:-~/.cache}/quickshell/matugen-colors.json`. Generate it with
Matugen’s **quickshell** template (input `templates/quickshell.json`, output
`~/.cache/quickshell/matugen-colors.json`). When that file is valid, it drives
`bg`, `surface`, `elevated`, `fg`, `muted`, `accent`, `accentAlt`, `danger`,
`borderSubtle`, frame + panel fills, and shader accent. `success`/`warning`
remain built-in because the template doesn’t provide them. The hardcoded palette
above is only the no-Matugen/fallback palette; persisted `Settings.data.accent`
is used only when Matugen primary color isn’t available.

## Optional Hyprland blur (not applied)

This shell keeps readable opaque-ish fills. If you want compositor blur, add a
layer rule for your Hyprland version. Hyprland here uses the Lua `hl` API;
the fields below are *not* verified against your config — run
`hyprctl configerrors` after adding them:

```lua
hl.layer_rule({
    name = "monarch-shell-blur",
    match = { namespace = "monarch-shell-surface" },
    blur = true,
    ignore_alpha = 0.3,
})
```
Older Hyprland conf builds use `layerrule = blur, monarch-shell-surface` +
`layerrule = ignorealpha 0.3, monarch-shell-surface`. No-blur fallback: the fills
already contrast without compositor blur.

## Structure

```
shell.qml            entry point; one SurfaceField + FrameReserve per monitor
theme/               Theme, Motion (tokens; reads Settings)
animations/          Spring (jelly/soft/snappy/fast), Fade
shaders/             surface.frag — frame + up to 4 bodies in one SDF shader
surfaces/            SurfaceField, Surface, FrameReserve
core/                ShellState (IPC + open/close), Settings
services/            WallpaperService (wp-picker daemon), SystemService
                     (Pipewire audio, Wi-Fi, keyboard layout), ThumbnailService
components/          IconButton, Pill, VolumeSlider, GlassSurface, GlassButton
modules/             TopBar, SidePanel, QuickPanel, Launcher
```

## Adding a surface (max four per monitor)

```qml
Surface {
    edge: "bottom"       // top | bottom | left | right
    feel: "jelly"        // jelly | soft | snappy | fast
    bodyWidth: 420
    bodyHeight: 300
    centerRatio: 0.75    // position along the edge
    gap: Theme.gap
    contentFadeStart: 0.6
    requestedOpen: ShellState.quickOpen
    onActivated: ShellState.toggle("quick")
    Text { text: "Hello"; color: Theme.fg }
}
```

## Dependencies

- Quickshell 0.3.2 + Qt 6.12, Hyprland, qt6-shadertools (`/usr/lib/qt6/bin/qsb`)
- Fonts: Adwaita Sans, JetBrains Mono, JetBrainsMono Nerd Font (fallbacks safe)
- **wp-picker** (CLI `wp-picker --set FILE --monitor NAME`; it selects
  hyprpaper / mpvpaper / awww per file type; hyprpaper + mpvpaper + ffmpeg
  present; neither called by anything else while testing)
- `nmcli` (Wi-Fi), Pipewire (audio), Hyprland (workspaces/keyboard layout),
  `hyprlock` for `>lock`, status-notifier tray apps
- `ffmpeg` (video wallpaper thumbnails)
- Known distro warning: Quickshell built against Qt 6.12.0 vs system Qt
  6.12.1; harmless for this shell but rebuild the `quickshell` package if you
  see crashes. Launcher `keywords`, `Rotation`-style X-axis tilt are not used;
  notifications, lock screen, per-widget registry are out of scope.

## Verification reached

- **L2/L3:** loads in Quickshell with no warnings/errors from our files; IPC
  toggles; content; morph; multi-monitor; persisted settings; reserved space
  checked with `hyprctl monitors -j`. Hover open/close and auto-hide are wired
  (hover strip, 300 ms close timer, `requestedOpen`/`hoverOpen`); keyboard
  injection for end-to-end verification was unavailable in this session.
- **L4:** screenshots reviewed on **eDP-1 1920×1080** and **HDMI-A-1
  2560×1440** (frame, top, left, quick, launcher, scroller, current-pick
  centred, border thickness changes). Interaction coverage: open/close via IPC
  and hover; launcher keyboard handling written; Wi-Fi/audio/keyboard reflect
  live service state; **not run** exhaustive keyboard injection, blur rules, or
  monitor hotplug; keybinds above are suggestions, nothing was added to your
  Hyprland config.
