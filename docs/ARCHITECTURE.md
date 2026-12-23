# Monarch Shell 2.0 — Architecture

Source of truth: this repository. Vision: `~/instructions`. Audited 2026-12-20 at
commit `4c3d974` (Quickshell 0.3.2 / Qt 6.12, Hyprland 0.57.2 Lua).

## Entry point and process model

`shell.qml` is a single `Scope`. It owns one global `NotificationServer`
(`keepOnReload: true`), a per-monitor `Variants { model: Quickshell.screens }`
block, and the `monarch-ls` session lock (`WlSessionLock`). IPC targets:
`monarch-shell` (ShellState), `widget-editor` (DesktopWidgetState),
`wallpapers` (WallpaperService), `recorder` (RecorderService), `monarch-ls`.

Per monitor the scope creates: one `SurfaceField` (fullscreen transparent shader
window, top layer, holds up to 8 `PopupSurface` children), one `FrameReserve`
(4 invisible edge strips that reserve the frame band), one `SettingsWindow`,
one `NotificationToast`, one `DesktopWidgetLayer`, and one `PopupEditor`
(overlay layer; only primary shows the inspector).

## Module map

| Dir | Role |
| --- | --- |
| `core/` | 7 `qs.core` singletons: `ShellState` (panel open flags + IPC), `Settings` (persisted prefs), `Matugen` (external palette), `WidgetRegistry` (widget definitions), `DesktopWidgetState` (instances + editor draft), `PopupConfig` (popup layout registry), `PopupEditState` (editor modal state) |
| `theme/` | `qs.theme` singletons `Theme` (design tokens, reads Settings) and `Motion` (springs, curves, easing) |
| `animations/` | `qs.animations` non-singletons: `Spring`, `Fade`, `StaggeredReveal`, `Jelly` |
| `surfaces/` | `SurfaceField` (shader + mask + glass capture), `Surface` (one morphing panel), `PopupSurface` (config→Surface), `FrameReserve` |
| `components/` | `qs.components` reusable visuals/controls: `IconButton`, `EditButton`, `MaterialShape` (+ `shapes.js`), `GlassSurface`, `GlassButton`, `Pill`, `Tray`, `VolumeSlider`, `SettingsToggle/Slider/Choice`, `RoundedImage`, `DesktopWidgetWindow` |
| `modules/` | `qs.modules` popup/editor content: `TopBar`, `SidePanel`, `QuickPanel`, `Launcher`, `Notifications`, `NotificationToast`, `SettingsWindow`, `PopupEditor`/Ghost/Inspector, `DesktopWidgetLayer`/Editor; plus `modules/widgets/` widget QML files |
| `services/` | `qs.services` singletons: `WallpaperService`, `SystemService`, `ThumbnailService`, `RecorderService`, `AudioVisualizerService` |
| `modules/Wallpaper*.qml` | `WallpaperLayer` (one per screen) → `WallpaperView` (transitions, `reveal.frag`) → `WallpaperSlot` (image or video); `WallpaperFlight` (fly-out, `flight.frag`). Source of truth: `~/.config/wp-picker/state.json` |
| `lock/` | `qs.lock` (aliased `LockUi` in shell.qml): `Theme`, `LockScreen`, `PowerButton`, `LangWidget`, local `MaterialShape`/`shapes.js` |

## State and configuration

- `ShellState`: six writable booleans (`topOpen`, `sideOpen`, `quickOpen`,
  `launcherOpen`, `notificationsOpen`, `settingsOpen`), toast state
  (`toastNotification`, `toastVisible`, `toastMs`), `show/hide/toggle/closeAll`,
  `showToast/hideToast`. Guards only `PopupEditState.editMode`. All flags are
  global — every monitor's `PopupSurface` reads the same value.
- `Settings`: `Settings.data.<key>` (JsonAdapter alias), `Settings.set(key,value)`
  with validation/clamping, 40 ms debounced `FileView.writeAdapter()` to
  `statePath("monarch-shell/settings.json")`.
- `PopupConfig`: 5-entry registry (`top/side/quick/launcher/notifications`),
  `normalize*` validation, `patch/reset/resetAll`, block helpers; whole layout
  serialized as one JSON string in `popups.json` (60 ms debounce).
- `DesktopWidgetState`: normalized 0..1 widget instances + editor `draft`,
  per-widget settings, `statePath("monarch-shell/desktop-widgets.json")`.
- `PopupEditState`: `editMode`, `selectedId`, `dragEdge`; `enter/exit/select`.

## Surfaces and overlays

`Surface` is non-visual geometry: `t` from `Spring(open?1:0)` drives the melt-out
stretch (`t<=0.6`) and detach (`t>0.6`); `link` and `k` feed the shader neck;
`Jelly.squish` adds capped squash/stretch about the edge-facing anchor;
`contentOpacity` (after `contentFadeStart`) becomes `contentShowing`, the hook
used by modules' staggered entrances. Popup content is embedded via the
`content` alias; input is via `hitArea` (hover strip) and `contentArea` masks.

`SurfaceField` draws frame + up to 8 bodies in one shader
(`shaders/surface.frag.qsb`), builds a 16-region input mask, and takes one still
screencopy frame on 0→N popup open for the glass backdrop.

Layer stack: `Bottom` desktop widgets → `Top` surfaces/settings/reserve →
`Overlay` editors/toast → `WlSessionLock`. Each window sets its own namespace,
layer, `keyboardFocus`, `exclusiveZone`, `visible`, `mask`, and Escape handling.

## Design system and animation

`Theme` centralizes palette, alpha/fills, frame geometry, radii, spacing (`unit`),
typography, and durations; `Motion` centralizes spring/damping, curve list and
easing. `Spring`, `Fade`, `StaggeredReveal` (fade + rise, index-delayed) and
`Jelly` (damped spring squash) are the animation primitives. `StaggeredReveal`
is used by TopBar/SidePanel/Launcher/Notifications; QuickPanel reimplements it
inline for dynamic slots.

## Key flows

- Popup open: IPC/keybind → `ShellState.toggle(id)` → per-monitor surface
  `requestedOpen` → `Spring` moves `t` → shader neck → `contentShowing` →
  module `StaggeredReveal`.
- Notification: `NotificationServer.onNotification` → track + `showToast` →
  focused-monitor `NotificationToast` banner → click opens notification centre.
- Widgets: `WidgetRegistry` definition → `DesktopWidgetWindow` Loader → widget;
  editor edits `DesktopWidgetState.draft` (currently persisted immediately).
- Session lock: `lockScreen()` → `grim` per monitor → `WlSessionLock` →
  `LockScreen` PAM (`pam/password.conf`) → `releaseLock()`.

## Refactor seams (from the audit)

1. Duplicate state: `Hyprland.focusedMonitor` read in 3 places; keyboard layout
   fully duplicated in `SystemService` and `lock/LangWidget`; Matugen palette
   duplicated in `core/Matugen.qml` and `lock/Theme.qml`; MPRIS `values[0]` in
   QuickPanel and MediaWidget; `isPrimary` in shell.qml and DesktopWidgetLayer.
2. Two edit modes with ad-hoc cross-coupling; `ShellState` guards only one.
3. Three persistence implementations (40/60 ms, different adapter shapes),
   `clamp`/`clone`/`num` each defined 2–3 times; schemaVersion never validated.
4. Many hardcoded durations, radii, font sizes and hover/press alphas despite
   Theme tokens; `lock/Theme.qml` is a parallel design system.
5. Escape/outside-click/focus handled per module; no overlay manager.
6. `DesktopWidgetState.cancelEdit()` saves rather than discards (violates
   transactional editing rule).

These seams drive the Phase 1 work in `ROADMAP.md`.

## Monarch Studio (Phase 2)

Pure logic (no QML types; unit-tested with node via `tests/run.sh`):

| File | Role |
| --- | --- |
| `core/Layout.js` | `snapMove`, `resizeRect` (8 handles), alignment guides, grid |
| `core/EditHistory.js` | undo/redo over JSON snapshots (limit 100) |
| `core/LayoutIO.js` | layout export/import with validation and monitor remapping |
| `core/WidgetSchema.js` | settings-schema defaults and coercion |

State and UI:

- `DesktopWidgetState` owns the edit draft, history, gestures (a drag is one
  undo step, recorded on first change), `place()` for exact geometry,
  `moveToScreen`, `copyLayout`, export/import. Nothing is saved until
  `saveEdit()`; `cancelEdit()` discards the draft and rolls back theme previews.
- `Settings` has a transaction (`begin/commit/rollbackTransaction`): theme
  tokens apply live for preview but reach the disk only on commit.
- `WidgetRegistry` is the widget API: see the header comment for entry fields.
- `modules/studio/` (`qs.modules.studio`): `StudioPanel` (shared chrome),
  `WidgetLibrary`, `WidgetInspector`, `ThemePanel`, `EditorContextMenu`,
  `ResizeHandles`, `SnapGuides`. `modules/DesktopWidgetEditor.qml` wires them.
- Layout files: `<state>/monarch-shell/widget-layout-export.json` (written by
  Export) and `widget-layout-import.json` (read by Import; place the file
  there, imports replace the draft and are undoable until Done).

Widget API quick reference (entry in `WidgetRegistry.definitions`):
`id, name, description, glyph, category, component, width, height`, optional
`minWidth/maxWidth/minHeight/maxHeight`, `version`, `services`, and
`settings: [{ key, label, type: bool|choice|number|text, default, options,
min, max, step, maxLength }]`. A widget reads values with
`DesktopWidgetState.setting(instanceId, key, default)` and receives
`instanceId` from `DesktopWidgetWindow` if it declares that property.
