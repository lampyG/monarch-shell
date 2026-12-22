# Monarch 2.0 — Roadmap

Master plan: `~/instructions`. Work in this checkout (`monarch-shell2.0`).
Each increment: inspect → implement → `qmllint` → runtime smoke test → logs →
docs/progress. Validate each phase before moving on.

## Phase 1 — Unification (in progress)

Foundation before feature expansion. Targets from the audit:

- [ ] **Central focus/monitor state** (`core/FocusState.qml`): focused monitor,
      active workspace/title; migrate TopBar, NotificationToast, SettingsWindow,
      RecorderService. Deterministic fallback when Hyprland is unavailable.
- [ ] **Central event coordination**: one place for cross-surface arbitration
      (panel ↔ settings ↔ editors), replacing ad-hoc checks in ShellState,
      PopupEditState, DesktopWidgetState and module buttons.
- [ ] **Unified design system**: consume one token set everywhere; eliminate the
      parallel `lock/Theme.qml` palette and `lock/MaterialShape`/`shapes.js`
      forks; add tokens for hover/selected/pressed alphas, radii, durations,
      font sizes, specular alphas; wire or remove dead tokens.
- [ ] **Unified interaction**: central Escape/outside-click/focus contract via
      a shared overlay manager; consistent hover/press feedback (IconButton vs
      EditButton vs Tray); keyboard navigation.
- [ ] **Unified navigation**: single Studio entry point linking popup editor,
      widget editor and theme customization; Quick Settings → Settings;
      Launcher → command surface; Notifications → Centre.
- [ ] **Unified overlay manager**: own popup list, open bindings, layer/focus/
      mask policy, priority, dismissal, positioning, monitor gating, transitions.
- [ ] **Config reliability**: shared JS utils (`Util.js`), one debounce/schema
      policy, validation/migration, atomic writes, transactional widget editing
      (cancel must discard drafts), external-modification detection.
- [ ] **One source for repeated lists**: popup feels/curves, colour swatches,
      `isPrimary`, widget registry (qmldir vs WidgetRegistry).
- [ ] **System-service hardening**: `missing`/`failed` states for nmcli,
      hyprctl, wf-recorder/slurp; thumbnail placeholder; remove polling where
      signals exist; guard empty `XDG_RUNTIME_DIR`.
- [ ] Consolidate QuickPanel's inline stagger into `StaggeredReveal`.

Completion criteria: global theme changes propagate; shared state not
duplicated; related surfaces transition coherently; focus/dismissal consistent;
existing functionality intact; modular architecture retained.

## Phase 2 — Monarch Studio (in progress; implemented, awaiting runtime verification)

- [x] Widget API: registry metadata + settings schema (`core/WidgetSchema.js`);
      inspector controls generated from the schema; values validated on load,
      edit and import. Adding a widget = one component file + one registry entry.
- [x] Widget library: search, category filter, aspect-ratio preview cards
      (static; live widgets may start services), add.
- [x] Visual editor: drag, 8 resize handles, grid + widget/edge/centre snapping
      with alignment guides (`core/Layout.js`), right-click menus, undo/redo
      (one step per drag), numeric inspector, save/discard.
- [x] Per-monitor layouts: move widget to monitor, copy layout to monitor.
- [x] Import/export of layouts (`core/LayoutIO.js`), validated, undoable.
- [x] Basic live theme-token editing, transactional (`Settings` transaction).
- [x] Studio navigation: widget editor <-> popup editor <-> theme panel.
- [x] Panel customisation: already provided by the popup editor (position,
      size, blocks visibility/order, feel); now reachable from Studio.
- [ ] Runtime verification of all of the above in a live Quickshell session.
- [ ] Layouts keyed by monitor *name* only (see KNOWN_ISSUES).

## Phase 3 — Hyprland integration (in progress; Control Center v1 and Config Studio v1 confirmed working by the user on Hyprland 0.57.2)

- [x] Control Center v1: gaps, border, rounding, opacity, blur, shadows, animations toggle, basic input (`HyprlandService`, `modules/hypr/ControlCenterPage.qml`).
- [x] Config Studio v1: edit/save/backup/restore/diff/lint/reload (`HyprConfigService`).
- [x] Runtime verification of the above (user-reported; writes go through `hyprctl eval` with read-back check).
- [ ] Remaining: monitors, workspace/window rules, keybinds, gestures, curves, window overview, workspace previews; Config Studio highlighting, search/replace, profiles, last-known-good.

- Control Center (gaps, borders, colours, rounding, blur, animations, input,
  monitors, workspaces, rules, keybinds) via supported IPC only; live vs
  reload-required clearly distinguished.
- Lua Config Studio: safe editing of the actual `hyprland.lua` (backups,
  profiles, diff, validation, atomic writes, rollback, external-change
  detection). Verify `hl.*` APIs before offering assistance.
- Workspace/window overview complements Hyprland; no conventional dock.

## Phase 4 — Desktop features (in progress)

- [x] Launcher v1 (UNVERIFIED at runtime): fuzzy matching, persisted recents, safe calculator (`core/Search.js`, tested), web-search row, settings-page jump commands.
- [ ] Launcher: files, clipboard history, windows, workspaces, user-defined commands (need external tools / verified Hyprland dispatch under Lua).
- [ ] Notifications, Quick Settings, dashboard, media/Cava.

- Advanced launcher (fuzzy, recents, calculator, files, web, clipboard,
  commands, windows, workspaces, settings search).
- Quick Settings improvements (NetworkManager, BlueZ, PipeWire, UPower,
  MPRIS, brightness with missing-`brightnessctl` fallback).
- Notifications: grouping, history, DND, per-app prefs, urgency, duration,
  sounds, quick actions — sharing state/design with Centre.
- Dashboard widgets and Cava styles/layouts; no dock dependence.

## Phase 5 — Customization (in progress; UNVERIFIED at runtime)

- [x] Theme presets (6) and workspace profiles (tokens, optional widget layout and wallpapers), save/apply/delete/export/import, never automatic (`core/Profiles.js` tested, `services/ProfileState.qml`, Settings > Profiles).
- [ ] Full Theme Studio (semantic colours, gradients, blur, shadows, typography), plugins/extension points, workspace-preference and visualizer settings in profiles, panel configuration in profiles.

- Theme Studio (colours, semantic roles, transparency, blur, shadows, borders,
  gradients, shapes, materials, typography, animations), presets, import/export.
- Workspace profiles (themes, wallpapers, widget/panel layouts, preferences).
- Plugin/extension points and import/export.

## Phase 6 — Polish (in progress; UNVERIFIED at runtime)

- [x] Diagnostics page (Settings > Diagnostics, `>diagnostics`): Quickshell/Qt/Hyprland versions, monitors, service status, baked shaders, missing optional tools, Hyprland config errors, copyable report (`core/Diagnostics.js` tested, `services/DiagnosticsService.qml`).
- [x] CI already runs `sh tests/run.sh`, which now includes search, profiles, hyprconfig and diagnostics tests.
- [x] Polling audit: keyboard-layout probe no longer polled every 10 s (event-driven). Remaining timers: Wi-Fi probe 10 s (nmcli, no event source wired), recorder 0.65 s/1 s (check they only run while recording), visualizer 5 s.
- [x] Wi-Fi status is event-driven (`nmcli monitor`, debounced); the poll is a 120 s safety net (10 s only if the monitor is down). Recorder timers run only while recording.
- [x] Atomic writes: every state `FileView` (settings, popups, desktop widgets, profiles, Hyprland overrides, config studio) sets `atomicWrites: true`.
- [x] Multi-monitor: widgets saved for a disconnected monitor appear on the primary one and are clamped on screen (`core/Monitors.js`, tested); the saved layout is not rewritten, so replugging restores it.
- [x] Accessibility: shared focus ring token, Tab focus + Enter/Space activation + `Accessible` role/name on IconButton, EditButton, SettingsToggle, SettingsChoice; WCAG contrast audit of the live palette in Diagnostics (`core/Contrast.js`, tested).
- [x] CI: QML syntax gate (`tools/check-qml.sh`) and shader compile gate (`tools/check-shaders.sh`), both with negative controls verified.
- [x] ThumbnailService retries a failed thumbnail once after 60 s.
- [ ] Not done / needs a live session: runtime verification of every page from Phases 3-6; outside-click dismissal; focus order inside Settings pages other than the shared controls; full migration of hardcoded durations/radii/font sizes to tokens; Settings-wide keyboard navigation.

- Performance (bindings, timers, process spawning, images, shaders).
- Multi-monitor reliability, keyboard-only flows, diagnostics panel (versions,
  monitors, shaders, deps, services, config errors).
- Automated tests/CI where practical; documentation and acceptance criteria.

## Validation toolkit

- `qmllint <files>` (system `/usr/bin/qmllint`).
- `qs -d -p <this checkout>` then `qs -p <this checkout> log`.
- `grim -t png -o <monitor> /tmp/opencode/*.png` for visual checks.
- `/usr/lib/qt6/bin/qsb --qt6 shaders/x.frag -o shaders/x.frag.qsb`.
- Never use `qs kill`; kill the specific PID from `qs list --all`.
