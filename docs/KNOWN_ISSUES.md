# Monarch Shell 2.0 — Known Issues

Baseline audit 2026-12-20, commit `4c3d974`. Verified against Quickshell 0.3.2,
Qt 6.12, Hyprland 0.57.2 (Lua config). Items are grouped by area; Phase 1
targets are marked `[P1]`.

## Runtime / environment

- Quickshell built against Qt 6.12.0 while system Qt is 6.12.1 → warning on
  launch. Harmless so far; package rebuild out of scope.
- `brightnessctl` is not installed → no brightness integration; any new
  display control must degrade gracefully.
- `qsb` is not on PATH; use `/usr/lib/qt6/bin/qsb` or `./build-shaders.sh`.
- The active shell is launched from `~/monarch-shell-personal/shell.qml` by
  `~/.config/hypr/hyprland.lua`; this checkout is not yet the running instance.
  Do not edit the user's Lua config without asking.
- Only one notification daemon may own `org.freedesktop.Notifications`; with
  mako/dunst running the notification list is silently empty (no UI indicator).
- `XDG_RUNTIME_DIR` may be empty → lock screenshots go to unqualified paths and
  the lock still engages after a 1.5 s timeout with no visible background.
- `Hyprland.focusedMonitor === null` makes Toast and Settings windows fall back
  to *all* monitors, producing duplicates. `[P1]`

## State / architecture `[P1]`

- Focused monitor read independently in NotificationToast, SettingsWindow,
  RecorderService; active workspace/title derived separately in TopBar.
- Keyboard layout stack fully duplicated: `SystemService.qml` and
  `lock/LangWidget.qml` both spawn `hyprctl devices -j`, listen to
  `activelayout`, map codes, and call `switchxkblayout`.
- Matugen palette read twice with identical adapters/fallbacks: `core/Matugen.qml`
  and `lock/Theme.qml`; `tint()` duplicated in lock theme and Theme.
- Two edit modes (`PopupEditState`, `DesktopWidgetState.editMode`) cross-coupled
  ad hoc; `ShellState` guards only popup edit mode. `widget-editor enter` IPC
  leaves panels open unlike the GUI path.
- QuickPanel and SettingsWindow "edit popups" toggle `PopupEditState` without
  closing the caller, so the editor opens over an open panel/window.
- Resolved: `core/OverlayManager.qml` now owns topmost priority and dismissal;
  an application-wide Escape shortcut covers surfaces without focused inputs.
  Outside-click dismissal is still not implemented (would require a full-screen
  input region while a panel is open, changing the click-through contract) —
  deferred to Phase 6.
- Repeated lists kept in sync by comment only: `Settings.popupCurves` vs
  `Motion.curves`; `PopupConfig.feels` vs `PopupInspector.feelOptions`;
  colour swatches in `WallpaperService` vs `SettingsWindow`; `isPrimary` in
  shell.qml and DesktopWidgetLayer; widget list in `widgets/qmldir` (unused)
  and `WidgetRegistry`.
- `SystemService.exec()` is an unused generic command escape hatch.

## Configuration reliability `[P1]`

- `DesktopWidgetState.cancelEdit()` persists the draft instead of discarding it
  ("all edits are persisted immediately"); Cancel behaves like Save.
- `DesktopWidgetState.resetDraft()` replaces the draft with *defaults*, not an
  undo; the editor's "Reset" is a destructive factory reset behind a neutral
  label.
- Three persistence paths with different debounce (Settings 40 ms, PopupConfig
  60 ms, DesktopWidgetState 40 ms) and adapter shapes (structured vs a
  stringified `json` blob). `schemaVersion` is written but never read/migrated.
- `clamp`/`clone`/`num` duplicated across Settings, PopupConfig,
  DesktopWidgetState (clamp has different signatures).
- `Settings.data` is a public alias to a mutable JsonAdapter; no enforcement
  that callers use `set()` (currently they do).
- No atomic writes or concurrent-modification detection; `Settings` reloads
  eagerly on file change with no echo guard (PopupConfig has one).

## Visual / interaction `[P1]`

- `lock/Theme.qml` is a parallel design system: different radii (18 vs 14),
  duration (260 vs 220), fallback palette, and a simplified `MaterialShape`/
  `shapes.js` fork lacking borders, `stretch`, reduce-motion and `rounded`.
- ~30 hardcoded animation durations (90/120/140/160/170/180/200/260/300/350…)
  and ~15 font sizes despite `Theme` tokens; dead tokens (`sizeDisplay`,
  `barHeight`, `thickness`, `rounding`, `accentAlt`, `success`, `warning`,
  `durSlow`) and unused components (`Pill`, `GlassButton`).
- Hover/press feedback inconsistent: `IconButton` vs `EditButton` vs `Tray` vs
  `SettingsChoice` use different alphas/shapes; most MouseAreas set a pointing
  cursor, the icon/edit buttons do not.
- `QuickPanel.qml` reimplements `StaggeredReveal` inline for dynamic slots.
- Shader design constants hardcoded: `surface.frag` 16/32/1.5/0.85; liquidglass
  lighting constants; `SurfaceField` edgeFill alpha 0.55; GlassSurface defaults.

## Services / degradation

- Resolved (Phase 6, unverified at runtime): Wi-Fi uses `nmcli monitor`; layout is event-driven. A 120 s fallback poll remains.
- No `missing`/`failed` flags for nmcli/hyprctl (SystemService) or
  wf-recorder/slurp (RecorderService); failures are silent.
- `ThumbnailService`: failed thumbnails are retried once after 60 s; after a second failure the entry still shows an empty source until reload.
- `AudioVisualizerService` handles cava well (`missing`/retry/widget message)
  but `missing` is sticky until reload.
- `Mpris.players.values[0]` read in both QuickPanel and MediaWidget.
- Recorder screen fallbacks to focused monitor with no user-visible error.

## Documentation drift

- README settings table omits `popupCurve`, `popupDuration`, `bounceStrength`,
  `bounceWobble`, `bounceSpeed`.
- README "up to eight surfaces" vs five wired in shell.qml; `services/` list
  omits RecorderService and AudioVisualizerService; `animations/` list omits
  StaggeredReveal/Jelly.

## Phase 2 (Monarch Studio)

- **Not yet verified in a live Quickshell session.** Pure logic is unit-tested
  (`sh tests/run.sh`) and all QML passes syntax lint, but import resolution of
  `Quickshell.*` could not be checked outside the target machine. Treat the
  editor UI, `Process`-based import and `execDetached`-based export as
  untested until run.
- Layouts are keyed by monitor name. Widgets of a missing monitor are shown on the primary monitor (Phase 6) but their saved `screen` is unchanged; moving them in the editor does not re-home them unless "Move to monitor" is used.
- Widget window stacking order on the desktop layer cannot be controlled, so
  there is no bring-to-front/send-to-back.
- Library cards are static previews, not live widget renders.
- Import/Export use fixed file names in the state directory (no file picker).
- Escape in the widget editor discards the draft (existing behaviour); use Done
  to keep changes.
- Theme panel edits only the `Settings` keys listed in `Settings.transactionKeys`;
  popup feel/curve/bounce settings are still edited in Settings.
- Per-widget settings are limited to what a widget reads; only Clock (24h, date)
  and Audio Visualizer (style, direction) declare schemas so far.

## Phase 3 (Hyprland Control Center / Config Studio) — v1 confirmed working by user; details below partly outdated (writes now use `hyprctl eval`, `keyword` is rejected on Lua configs)

Written in a sandbox without Hyprland, Quickshell or `qmllint`; only the pure
logic in `core/HyprConfig.js` is tested (`tests/hyprconfig.test.js`, node).
Everything below must be checked in a live session before being relied on.

- `hyprctl keyword` / `getoption` behaviour under Hyprland 0.57 Lua configs is
  not verified. The service trusts only the compositor's reply and read-back;
  options `getoption` does not know are hidden. If `keyword` is rejected under
  Lua configs, the Control Center will show the error and change nothing.
- Control Center values are stored in Monarch's state
  (`hypr-overrides.json`) and re-applied at login. They are NOT written into
  the user's Lua config (no verified `hl.*` write API). A Hyprland reload
  restores the user's own values until Monarch re-applies at next login.
- Config Studio: backup-before-save, external-change detection, diff, restore,
  reload are implemented. `FileView.atomicWrites` is assumed from Quickshell
  docs, not verified on 0.3.2. Lint is a bracket/string heuristic, not a Lua
  parser. Missing: syntax highlighting, autocomplete (no verified `hl.*` API
  list), formatting, search/replace, profiles, import/export, last-known-good.
- Not started: monitors, workspaces rules, window rules, keybinds, gestures,
  animation curves, window overview, workspace previews.

## Bluetooth page (UNVERIFIED at runtime)

- Uses `Quickshell.Bluetooth` via `SystemService.btAdapter`. Property and method
  names used (`discovering`, `devices.values`, `paired`/`bonded`, `connect()`,
  `disconnect()`, `pair()`, `forget()`, `battery`) come from Quickshell's API as
  I know it, not checked against the installed 0.3.2.
- No BlueZ pairing agent: devices needing PIN/passkey confirmation may fail to pair.
- Scanning auto-stops after 30 s or when the page is hidden.

## Phase 6 (Polish)

- **Nothing in Phase 6 was run against a live Quickshell/Hyprland session.** Verified: node logic tests (`sh tests/run.sh`), QML syntax gate over all 77 files (PySide6 6.12 `qmllint`, import/type warnings ignored because Quickshell is not installed), shader compile gate (Qt 6.4 `qsb`, not the 6.12 used for the committed packs).
- `nmcli monitor`, `atomicWrites`, `Accessible.*`/`activeFocusOnTab` behaviour and the focus ring are unverified on the target. Focus ring only shows where the window actually receives keyboard focus (panels using `WlrKeyboardFocus.None` will not).
- `Accessible.*` is exposed to Qt's accessibility bridge; whether a Wayland screen reader (AT-SPI) picks it up under Quickshell is untested.
- Outside-click dismissal is still not implemented (needs a full-screen input region, which changes the click-through contract).
- Hardcoded durations/radii/font sizes are not fully migrated to Theme tokens.
- Contrast audit reports; it does not auto-correct palettes.

## Wallpaper engine

- Not run under Quickshell or Hyprland: the flight overlay, the card position in
  the `wp-picker` window and daemon takeover are unverified.
- Videos, GIFs and keyboard or profile changes skip the fly-out.
