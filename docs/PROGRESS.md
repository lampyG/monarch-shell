# Monarch 2.0 — Progress Record

Working copy: `/home/loker/monarch-shell2.0` (copied from public `~/monarch-shell` at commit `4c3d974`).
Source of truth for this work: `~/instructions` (master agent instructions).
New Hyprland instance: one virtual monitor `WAYLAND-1` (2492x1372), Lua config `~/.config/hypr/hyprland.lua`.

## Environment (verified 2026-12-20)

- Quickshell 0.3.2 (Arch), built against Qt 6.12.0; system Qt 6.12.1 (warning on launch, harmless).
- Hyprland 0.57.2 (Lua-based config). Single virtual monitor `WAYLAND-1`.
- `qsb` at `/usr/lib/qt6/bin/qsb` (not on PATH). `qmllint` at `/usr/bin/qmllint`.
- Present: `grim`, `notify-send`, `playerctl`, `pactl`, `wpctl`, `cava`, `matugen`, `hyprctl`.
- Missing: `brightnessctl` → display brightness must degrade gracefully.
- Running personal shell still points at `~/monarch-shell-personal/shell.qml`. Test instance for this checkout launched with `qs -d -p /home/loker/monarch-shell2.0` (Shell ID `d1e7084c…`, own state dir). Do not change user Lua config without asking.

## Completed work

### Audit & docs
- [x] Read master instructions.
- [x] Copied public repo into `monarch-shell2.0` (clean, commit `4c3d974`).
- [x] Full file inventory + environment/version verification.
- [x] Three parallel audits (core/config; surfaces/theme/components; services/modules/Hyprland).
- [x] Created `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/KNOWN_ISSUES.md`.

### Phase 1 increments (all validated)
- [x] `core/FocusState.qml` singleton (focused monitor, primary fallback, per-monitor
      workspace, active title, `activateWorkspace`). Migrated `TopBar`,
      `NotificationToast`, `SettingsWindow`, `RecorderService` to use it.
- [x] `lock/LangWidget.qml` now reads `SystemService.kbLayout/kbCode` and calls
      `SystemService.cycleLayout()` — removed its duplicate `hyprctl devices -j`
      process and raw-event listener.
- [x] `lock/Theme.qml` now consumes `core/Matugen` — removed the duplicate FileView
      and fallback palette.
- [x] Central edit-mode arbitration: `ShellState.editing`/`exitEditors()` guard both
      editors; `DesktopWidgetState.enterEdit()` closes panels; both edit modes exited
      when opening Settings.
- [x] Transactional widget editing: draft changes no longer touch saved `instances`
      or disk until `saveEdit()`; `cancelEdit()` truly discards; `resetDraft()` no
      longer persists factory defaults.
- [x] `core/Util.js` shared `clone/clamp/num/isList`; migrated `Settings.qml`,
      `PopupConfig.qml`, `DesktopWidgetState.qml` to it.
- [x] `core/MotionData.js` single source for popup curves/feels; migrated
      `Motion.qml`, `Settings.qml`, `PopupConfig.qml`, `PopupInspector.qml`.
- [x] `QuickPanel.qml` inline stagger replaced with shared `StaggeredReveal`.
- [x] `isPrimary` deduplicated through `FocusState.isPrimary()` in `shell.qml` and
      `DesktopWidgetLayer.qml`.
- [x] Service hardening: `missing`/`available` flags for `nmcli`/`hyprctl`
      (SystemService) and `slurp`/`wf-recorder` (RecorderService), following the
      `AudioVisualizerService` pattern.
- [x] README updated: new docs, services, animations, bounce settings keys,
      surface-count clarification, shared-state note.
- [x] Unified interaction tokens in `Theme.qml` (`hoverFill`, `idleFill`,
      `accentFill`, `accentBorder`, fill alphas); applied to `IconButton`,
      `EditButton`, `SettingsChoice` and `Tray`, with consistent pointing-hand
      cursors on the icon/edit buttons.

## Modified files

`docs/*.md` (new), `core/{FocusState.qml,Util.js,MotionData.js,qmldir,ShellState.qml,Settings.qml,PopupConfig.qml,DesktopWidgetState.qml}`,
`modules/{NotificationToast.qml,SettingsWindow.qml,QuickPanel.qml,PopupInspector.qml,DesktopWidgetLayer.qml}`,
`services/{SystemService.qml,RecorderService.qml}`,
`lock/{LangWidget.qml,Theme.qml}`, `theme/Motion.qml`, `theme/Theme.qml`,
`components/{IconButton.qml,EditButton.qml,SettingsChoice.qml,Tray.qml}`,
`shell.qml`, `README.md`.

- [x] `core/OverlayManager.qml` — single topmost-overlay priority and `dismiss()` /
      `closeAll()`; application-wide Escape `Shortcut` for surfaces without a
      focused input; local handlers in editors/SidePanel routed through it.
      IPC `monarch-shell dismiss` / `closeAllOverlays` added.
- [x] Schema version stamping/migration on load + write for Settings,
      PopupConfig and DesktopWidgetState; newer-version warning for popups.

## Remaining work

- Deferred to Phase 6 polish: full migration of hardcoded durations/radii/font
  sizes to Theme tokens; atomic writes; NetworkManager-driven Wi-Fi refresh to
  replace the 10 s poll.
- Phase 2: runtime verification in a live session; then Phase 3.

## Known issues

- System Qt minor-version mismatch warning; harmless.
- `brightnessctl` absent — no brightness integration yet.
- Notification server conflict with the personal instance in this test setup
  (expected; only one daemon may own the D-Bus name).
- `qmllint` returns 255 when given certain multi-file combinations with shared JS
  library imports; each file lints clean individually and the shell loads cleanly.

## Validation results

- `qmllint` clean per-file for all changed QML.
- Runtime smoke: `qs -d -p /home/loker/monarch-shell2.0` → "Configuration Loaded",
  no QML errors (two intermediate missing-import errors were found and fixed).
- IPC smoke: `widget-editor toggle/add/cancel` → state file unchanged after cancel
  (transactional editing confirmed).
- Visual: quick panel renders correctly on `WAYLAND-1` with unified stagger.

## Phase 2 — Monarch Studio (2026-12-20)

### Completed
- Pure logic with node tests (25 passing): `core/Layout.js`, `EditHistory.js`,
  `LayoutIO.js`, `WidgetSchema.js`; `tests/run.sh`, `.github/workflows/tests.yml`.
- `DesktopWidgetState`: undo/redo, gesture coalescing, `place()`, per-monitor
  move/copy, import/export, schema-validated settings, no disk writes while
  editing. IPC: `widget-editor undo|redo|exportLayout|importLayout`.
- `Settings` transactions; theme previews roll back on Close.
- `WidgetRegistry` schemas + helpers; Clock gained 24-hour and show-date options.
- New `modules/studio/` components; `DesktopWidgetEditor` rewritten around them
  (8 handles, snapping + guides, context menus, inspector, library, theme panel,
  Panels/Widgets navigation).

### Modified/new files
`core/{DesktopWidgetState,WidgetRegistry,Settings,OverlayManager}.qml`,
`core/{Layout,EditHistory,LayoutIO,WidgetSchema}.js` (new),
`modules/{DesktopWidgetEditor,PopupInspector}.qml`, `modules/studio/*` (new),
`modules/widgets/ClockWidget.qml`, `tests/*` (new), `.github/workflows/tests.yml`,
`docs/*`.

### Validation
- `sh tests/run.sh`: 25/25 pass (node 22).
- PySide6 `qmllint`: no syntax errors in any changed QML (Quickshell imports
  unresolvable off-target, so type-level checks were skipped).
- **Not run:** `qs -d` smoke test, drag/resize/undo interaction, import/export
  round trip on disk. These need the Hyprland machine.

## Phase 6 completion pass (2026-12-20)

### Completed
- Event-driven Wi-Fi (`nmcli monitor` + debounce); atomic writes on all state files; thumbnail retry.
- `core/Monitors.js` (+ test): orphaned-monitor widgets shown on primary, on-screen clamping in window and editor.
- `core/Contrast.js` (+ test): WCAG audit surfaced in Diagnostics page and copyable report.
- Accessibility: focus ring tokens, keyboard activation, `Accessible` metadata on shared controls.
- CI: `qml-syntax` and `shaders` jobs; `tools/check-qml.sh`, `tools/check-shaders.sh`.

### Modified files
`core/{DesktopWidgetState,Settings,PopupConfig,Diagnostics.js}`, `core/{Monitors,Contrast}.js` (new), `components/{DesktopWidgetWindow,IconButton,EditButton,SettingsToggle,SettingsChoice}.qml`, `modules/{DesktopWidgetEditor.qml,diagnostics/DiagnosticsPage.qml}`, `services/{SystemService,ThumbnailService,DiagnosticsService,ProfileState,HyprlandService}.qml`, `theme/Theme.qml`, `tests/{monitors,contrast,diagnostics}.test.js`, `tools/check-{qml,shaders}.sh` (new), `.github/workflows/tests.yml`, `docs/*`.

### Validation
- `sh tests/run.sh`: all pass (see below). `tools/check-qml.sh`: 77 files, 0 errors; negative controls (syntax error, duplicate id) fail as expected. `tools/check-shaders.sh`: 3/3 compile; broken shader fails as expected.
- **Not run:** `qs -d` smoke test, nmcli monitor, focus/keyboard flows, multi-monitor unplug. Needs the Hyprland machine.
