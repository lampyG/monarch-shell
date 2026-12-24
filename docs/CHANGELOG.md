# Changelog

Changes made on top of the uploaded `monarch-shell.zip`. QML syntax check
(`tools/check-qml.sh`) and `tests/run.sh` pass. Nothing here has been run in a
live Quickshell session, so treat runtime behaviour as untested.

## Shape widget

- New **Decoration > Shape** desktop widget: basic and Material 3 shapes, filled
  or outlined (line width, dashes), corner rounding, star points, arc length,
  theme or hex colours, gradient, opacity, stretch, rotation, spinning (also on
  beat) and pulse on beat.
- Shapes can go past the screen edges (24 px stays visible) via `offscreen: true`.
- Widgets can declare `bare: true` (no card behind them). Widget schemas gained
  `shape` and `color` field types, `section` headings and `when` conditions.

## Custom Media widget

- Shows your own image, GIF or video on the desktop, added with a button.

## Audio visualizer bars

- Redrawn as solid bars with optional peak marks. New per-widget settings: bar
  count, sensitivity, smoothing, spacing, style, anchor and peaks.

## Widget layers

- Each desktop widget can sit on the desktop (default), above windows or above
  everything. Raised widgets are click-through; none takes keyboard focus.

## Wallpaper engine and transitions

- The shell draws wallpapers on its background layer instead of `hyprpaper` and
  `mpvpaper`; ASCII mode uses the same layer and the same saved choice.
- Transitions: circle, wipe, diamond, blinds, pixels, random, none; matrix for
  ASCII. Still pictures fly out of the picker before the circle.
- `install.sh`, README and Settings text updated to match.
- Not yet run under Quickshell or Hyprland.

## Top panel

- **Double-click to stretch.** Double-clicking the top panel's hover strip (the
  same field that pins it on click) stretches it across the full screen width;
  double-click again restores it. The first click of the double-click is undone,
  so the pin state does not flip.
  `surfaces/Surface.qml`, `surfaces/PopupSurface.qml`, `shell.qml`
- **Forced pin and reserved space while stretched.** A stretched panel ignores
  hover-out, Escape and pin toggles, and the frame reserves room for it so
  windows are not placed under it. Un-stretching leaves it pinned open.
  `surfaces/Surface.qml`, `surfaces/PopupSurface.qml`,
  `surfaces/FrameReserve.qml`, `shell.qml`
- **Flush to the screen edge.** A stretched panel slides up over the border band
  instead of leaving an empty strip above its content; the reservation equals
  the panel height.
  `surfaces/PopupSurface.qml`, `shell.qml`

## Fixes

- **Hover on other popups did nothing while a popup was open.** A full-screen
  `HoverHandler` on each popup blocked hover for every popup strip beneath it.
  It is now attached to the content box and non-blocking.
  `surfaces/Surface.qml`
- **Popups use the border colour.** Popup bodies take the frame fill.
  `surfaces/SurfaceField.qml`
- **Transparency 0% was still translucent.** Fill alpha was the setting times a
  0.88 / 0.97 maximum; it is now fully opaque at 0%. The Glass theme keeps its
  own translucent base.
  `theme/Theme.qml`
- **Wi-Fi toggle never worked.** `nmcli radio wifi toggle` is not a valid
  command; it now sends `on` / `off` and re-checks the real state afterwards.
  `services/SystemService.qml`
- **Row layout glitches.** `IconButton` now reports its implicit size, so rows
  with changing labels space correctly. `VolumeSlider` keeps its handle inside
  its area so it no longer covers the value label.
  `components/IconButton.qml`, `components/VolumeSlider.qml`
- **Settings window overflow.** The section list scrolls inside the card and
  follows the selected section; the page area stays inside the card; maximum
  card height is 680 px.
  `modules/SettingsWindow.qml`
- **Quick panel clipping.** Its blocks scroll when they do not fit.
  `modules/QuickPanel.qml`

## New: laptop essentials

Settings pages (added at the end of the sidebar, indices 11-14):

| Page | Index | Contents |
| --- | --- | --- |
| Wi-Fi | 11 | radio switch, scan, connect with password, disconnect, forget, hidden networks, IP |
| Power | 12 | battery state and health, power mode, low-battery alerts, brightness, keyboard backlight, night light, airplane mode |
| Sound | 13 | output and microphone volume and mute, device pickers |
| Clipboard | 14 | history with search, copy back, delete, clear all |

New files:

- `services/NetworkService.qml`, `services/PowerService.qml`,
  `services/SoundService.qml`, `services/ClipboardService.qml`
- `modules/network/WifiPage.qml`, `modules/power/PowerPage.qml`,
  `modules/sound/SoundPage.qml`, `modules/clipboard/ClipboardPage.qml`
  (each with a `qmldir`)
- `components/LineEdit.qml`

Quick panel: new blocks `brightness`, `profile` (power mode) and `toggles`
(airplane mode, night light). Default quick panel height raised from 444 to 540;
a saved custom layout keeps its own height and gets the new blocks at the end.
`core/PopupConfig.qml`, `modules/QuickPanel.qml`

Launcher commands: `wi-fi`, `battery and power`, `sound`, `clipboard`.
`modules/Launcher.qml`

New settings keys (`core/Settings.qml`): `clipboardHistory` (true),
`lowBatteryNotify` (true), `lowBatterySaver` (false), `lowBatteryWarn` (20),
`lowBatteryCritical` (8), `nightLightTemp` (4000).

New IPC targets:

```
qs -c monarch-shell ipc call monarch-power brightnessUp | brightnessDown | kbdCycle | cycleProfile | toggleNightLight | toggleAirplane
qs -c monarch-shell ipc call monarch-sound toggleMicMute
qs -c monarch-shell ipc call monarch-clipboard show | wipe
```

Optional tools, detected at start-up (a missing one hides or greys its
controls): `nmcli`, `brightnessctl`, `power-profiles-daemon`, `hyprsunset`,
`libnotify`, `cliphist`, `wl-clipboard`. `README.md` lists them with example
keybinds.

## Known gaps

- Enterprise (802.1X) Wi-Fi and captive-portal sign-in are not handled.
- Lid-close and idle/suspend behaviour belong to `hypridle` / logind.
- The clipboard keeps everything copied, including passwords, until deleted.
- Settings pages 0-4 are fixed-layout and do not scroll.
