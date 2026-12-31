# AGENTS.md — geno-dots Quickshell project guide

This file is the repository's working guide for coding agents. Read the relevant source before editing; documentation describes intent, but current code is authoritative. Preserve working behavior and the shell's visual identity. Prefer a small, evidence-based change over a broad rewrite.

## Contents

- [Project overview](#project-overview)
- [Environment and launch](#environment-and-launch)
- [Repository map](#repository-map)
- [Runtime architecture](#runtime-architecture)
- [State ownership and lifecycle](#state-ownership-and-lifecycle)
- [Configuration](#configuration)
- [Animation framework](#animation-framework)
- [UI and design system](#ui-and-design-system)
- [Theme generation and assets](#theme-generation-and-assets)
- [External integrations](#external-integrations)
- [Development and verification](#development-and-verification)
- [Coding conventions](#coding-conventions)
- [Safety and operational boundaries](#safety-and-operational-boundaries)
- [Troubleshooting](#troubleshooting)
- [Change checklist](#change-checklist)

## Project overview

`geno-dots` is a Linux desktop shell for Hyprland, implemented primarily in QML with Qt Quick and Quickshell. It provides a top bar, Control Center, popup tools, notifications, OSDs, wallpaper-driven theme colors, a music player and system utilities. It is not a window manager, lock screen or general-purpose desktop environment; Hyprland owns workspaces, compositor rules and global keybinding dispatch.

The repository is organized as a Quickshell QML module. `shell.qml` is the `ShellRoot` entry point and `qmldir` registers the `Config`, `Appearance`, service singletons, feature modules and reusable components. `hypr/geno-dots.lua` is loaded from the user's Hyprland Lua configuration with `require("geno-dots")` and starts the shell plus external helpers.

The documented installation target is Arch Linux with Hyprland 0.55 or newer and Quickshell/Qt 6 packages. The installer uses `pacman` plus `yay` or `paru`; the QML code also depends on Quickshell modules and external desktop services. Do not assume the installer or every integration is portable to other distributions. The repository does not pin a Quickshell/Qt build in a lockfile.

## Environment and launch

Normal launch from the configured Hyprland session:

```bash
qs
```

The Lua module starts `awww-daemon`, `qs`, `playerctld daemon` and a `wl-paste --watch cliphist store` watcher on the Hyprland start event. `shell.qml` instantiates the main feature modules, notification server, DND persistence and eager service bootstrap.

Useful Quickshell operations (run in the user's graphical session):

```bash
qs ipc show
qs ipc call omnibox toggle
qs ipc call music rescan
qs log
qs kill
qs -d
```

`qs kill` followed by `qs -d` is the documented full shell restart/debug-launch path. Use the actual installed Quickshell CLI's help if flags differ by package build. Do not launch a second shell instance blindly; inspect the current process/session first.

## Repository map

| Path | Responsibility |
|---|---|
| `shell.qml` | Shell root, feature-module instantiation, notification server, persistent DND state and service bootstrap |
| `qmldir` | QML type and singleton registration; update it when adding a registered type |
| `config/` | Runtime config API, `Appearance` facade, internal defaults, sparse user file, generated schema/options and Matugen output |
| `components/` | Shared surfaces, popup primitives, notification card, QR UI, flickable and visual effects |
| `modules/` | User-facing feature windows/views and their composition |
| `services/` | Long-lived state, process/D-Bus integration and feature backends |
| `workers/` | WorkerScript JavaScript used for search/parsing tasks |
| `scripts/` | Executable helper programs, scanner, theme utilities, schema generator and config tests |
| `assets/` | App icons, notification art, profile/wallpaper preview and media assets |
| `matugen/` | Matugen config and Quickshell color template |
| `hypr/` | Hyprland Lua startup/keybinding integration |
| `systemd/` | User service unit for last-active MPRIS player tracking |
| `docs/` | Feature, setup, configuration, IPC, privacy, script and architecture documentation |
| `install.sh` | Arch Linux dependency/setup installer; system-mutating, do not run without approval |

Feature directories use the existing capitalization/layout: `modules/MusicPlayer`, `modules/NotificationPopups`, `modules/Keybinds`, plus lower-case feature folders such as `modules/omnibox`, `modules/controlcenter`, `modules/bar`, `modules/osd`, `modules/wallpaperSelector`, `modules/clipboard`, `modules/audioMixer`, `modules/emojies`, `modules/translator`, `modules/systemd` and `modules/powermenu`.

## Runtime architecture

### Startup and bootstrap

1. Hyprland loads `hypr/geno-dots.lua` and runs the start hooks.
2. `qs` loads `shell.qml` as the root shell.
3. `shell.qml` instantiates the feature modules and a `NotificationServer` that forwards notifications to `ServiceNotifs`.
4. `PersistentProperties` restores the DND flag under `reloadableId: "dndState"` and synchronizes it with `ServiceNotifs`.
5. The `serviceBootstrap` object references the 43 service singletons so their eager data loads happen at shell startup rather than on first popup open.
6. `qmldir` supplies the type/singleton names available to the QML tree. If a new QML component or singleton is referenced by type name, update `qmldir` as appropriate.

### Feature modules

Modules own visible windows and composition. Their usual shape is a wrapper/window plus one or more views and reusable subcomponents. They should request data/actions from services rather than duplicating process or D-Bus logic. Notable feature areas:

- `modules/bar/`: bar, bar wrapper and widget/panel components.
- `modules/controlcenter/`: Control Center window and audio, media, network, power, stats, notification and toggle cards.
- `modules/omnibox/` with `services/omnibox/`: app, calculator, data, file, web, terminal and QR modes.
- `modules/MusicPlayer/` with `services/media/`: library player, queue, track/tag editing, lyrics and Now Playing.
- `modules/NotificationPopups/` and `services/notifications/`: notification presentation and notification lifecycle.
- `modules/wallpaperSelector/` and `services/wallpapers/`: wallpaper discovery, thumbnails, preview, palette and application.
- Other modules provide clipboard, emoji, translator, audio mixer, systemd, keybind viewer, OSD and power-menu interfaces.

### Service domains

Services are QML singletons registered in `qmldir`; keep shared state and external integration in the owning service domain.

| Service directory | Main ownership |
|---|---|
| `services/appearance/` | Dynamic colors, Matugen preview and media-art accent extraction |
| `services/audio/` | PipeWire/Pulse-compatible audio state and CAVA visualization |
| `services/connectivity/` | NetworkManager, Bluetooth, KDE Connect and VPN state/actions |
| `services/media/` | Music index/playback, MPRIS/player discovery, lyrics and Now Playing session |
| `services/notifications/` | Notifications, history and DND behavior |
| `services/omnibox/` | Search-mode orchestration, results and query backends |
| `services/popups/` | Shared backing state/actions for clipboard, Control Center, emoji, keybinds, OSD, power menu and translator |
| `services/power/` | Battery, brightness and power-profile state/actions |
| `services/qr/` | QR payload/data operations |
| `services/shell/` | Hyprland events, screens, popup coordination, external apps, keyboard and recorder |
| `services/system/` | Bar state, resource/systemd/time information |
| `services/wallpapers/` | Wallpaper library, selection, palette and thumbnail work |

### Important control flows

- Global shortcuts are issued by Hyprland Lua through `qs ipc call <target> <function>` or a session D-Bus signal (screen recorder). IPC targets and functions are listed in `docs/ipc.md`.
- `ServiceShellState` owns the current active panel; `ServicePopupController` owns shared popup query/selection/focus-generation state. Views should not reach into other views to coordinate these states.
- `ServiceScreens` centralizes focused/cursor monitor selection and the initial/hotplug fallback query. Windows should use this instead of repeating monitor lookup expressions.
- `ServiceNotifs` owns notification/DND state; `NotificationServer` is the Quickshell entry point.
- `ServiceColors` maps the live Matugen JSON palette to QML-facing semantic color roles.
- `ServiceMusic` owns the library index, queue/playlist and playback process/socket behavior. `ServicePlayerctl`, `ServicePlayers`, `ServiceLyrics` and `ServiceNowPlayingSession` coordinate MPRIS discovery/metadata/lyrics/session behavior around it.

## State ownership and lifecycle

- **Shared, cross-view state belongs in a service singleton.** Use the feature's existing service rather than introducing a second property tree in a view.
- **Ephemeral view state stays in the view** when it only affects that one open view (for example transient expansion, local hover, or a temporary edit draft).
- **Popup coordination belongs to `ServicePopupController`**: popup name, query, selected row and focus token. Increment/check generation tokens where an async result or focus request could arrive after a newer open/query.
- **Cross-window active panel state belongs to `ServiceShellState`**; monitor targeting belongs to `ServiceScreens`.
- **Persistent DND is explicit** via `PersistentProperties` in `shell.qml`. Do not persist ordinary transient UI state unless a concrete restart-persistence requirement exists.
- **Processes have one owner.** Keep a `Process` or D-Bus connection close to the service that starts and monitors it. Do not launch duplicate daemons from multiple views.
- **Workers are asynchronous.** Validate/parse inputs before dispatch; when a worker protocol includes request IDs or generation tokens, ignore stale replies. Keep expensive search/parsing off the UI thread, but return structured results and surface failure states.
- **On teardown, stop what the component owns.** Stop timers, disconnect transient connections, terminate child processes when no longer needed, and clear listeners/state that should not survive a view. Avoid destroying shared singleton state from a view's `Component.onDestruction`.

`workers/` currently contains `keybindWorker.js`, `lyricsWorker.js`, `musicSearchWorker.js`, `qrPayload.js`, `systemdWorker.js` and `wallpaperSearchWorker.js`. These are QML JavaScript sources; some use `.pragma library`, so Node's parser cannot check them unchanged.

## Configuration

`config/user.json` is the only ordinary user-facing customization file. It is schema v2, sparse, and uses the groups `appearance`, `bar`, `ui`, `modules`, `notifications`, `paths` and `services`. Do not add a competing preferences file or ask users to edit internal defaults for ordinary changes.

Configuration ownership:

- User overrides: `config/user.json`.
- Internal defaults: `config/appearance.json`, `bar.json`, `ui.json`, `modules.json`, `notifications.json`, `paths.json`, `services.json`.
- Generated wallpaper theme: `config/colors.json` from Matugen; not a hand-maintained user preference file.
- Parser/normalizer/validator/merge: `config/UserConfig.js`.
- Generated public runtime allowlist: `config/UserConfigOptions.js`.
- Generated editor schema: `config/user.schema.json`.
- Runtime loader/API: `config/Config.qml`.
- Presentation facade: `config/Appearance.qml`.

Objects merge recursively. Arrays replace as a whole. Types are checked against generated defaults; integer defaults require integer input. Known numeric values are clamped to documented bounds; unknown keys are ignored with diagnostics. `_`-prefixed metadata keys are ignored. Only explicit `schemaVersion: 2` user configuration is accepted; unversioned and other-version files are rejected without conversion. Malformed/partial saves and transient read failures retain the previous valid snapshot. The only writer of `user.json` is the Settings panel (`services/popups/Settings.qml`, view in `modules/settings/`).

### Add or change a setting

1. Find the owning service/default/accessor and all consumers. Confirm there is no duplicate source or hardcoded bypass.
2. Add the default to its correct group file and expose it in the appropriate grouped `Config` accessor (or presentation-facing `Appearance` facade for shared visual tokens).
3. Wire the actual consumer to that accessor; a schema key alone does not make a setting effective.
4. If it is a stable user choice, add it to `PUBLIC_FIELDS` in `scripts/generate-user-schema.py` with a clear description and range/enum policy.
5. Run `python3 scripts/generate-user-schema.py`, then update `config/UserConfig.js` validation policy if needed.
6. Add a representative case to `scripts/test-user-config.mjs` and run the test.
7. Update `docs/configuration.md` or feature-specific docs if the user-facing meaning changed. Name new settings in `modules/settings/SettingsLabels.js` and place them in `modules/settings/SettingsCategories.js`.

Do not edit `UserConfigOptions.js` or `user.schema.json` manually; regenerate them. Do not put generated Matugen roles in `user.json` or edit `config/colors.json` by hand. See [configuration guide](docs/configuration.md).

## Animation framework

`components/effects/Material3Anim.qml` is registered as `ComponentMaterial3Anim` and owns shared motion policy, not component state. It exposes `enabled`, `scale`, `presets`, `preset(name)` and named feature timings. Presets are `instant`, `micro`, `quick`, `standard`, `emphasized`, `spatial`, `crossfade`, `ambient` and `continuous`. Defaults are configured through the internal appearance defaults and can be overridden using `appearance.animation` in v2 `user.json`.

When global motion is disabled, property animation durations are zeroed, scale feedback is neutralized and continuous decorative loops are disabled. User actions must remain immediate; never wait for an animation before performing an action. Component-owned state still belongs to the component. The singleton supplies timing/easing/curve policy.

For a new animation:

- Use `ComponentMaterial3Anim.preset("...")` or a named `feature` duration; do not invent per-component duration catalogs.
- Apply the preset's duration/easing/curve consistently to the animated property. Keep enter/exit behavior aligned with existing preset conventions.
- Keep interaction feedback short and responsive; do not use a spatial/crossfade preset for a hover or press acknowledgement.
- Ensure fast repeated state changes retarget smoothly rather than queuing stale animations.
- Stop infinite/ambient loops when the component is hidden, disabled or destroyed.
- Preserve gesture/seek/slider direct manipulation and non-animation service timers. A debounce/retry interval is not a visual animation and belongs to the owning service/config.

## UI and design system

`config/Appearance.qml` is the semantic presentation facade over `Config`. Use its existing roles for shared spacing, shape/radius, typography, border, state opacity, transparency, palette and component UI dimensions. Existing shared primitives include:

- `components/AuroraSurface.qml` and `components/Elevation.qml` for surface/elevation visuals.
- `components/PopupComponents/` for popup containers, content, buttons, chips, headers, items, lists and search.
- `components/NotificationCard.qml` and `components/StyledFlickable.qml`.
- `components/effects/RippleEffect.qml` and `components/effects/Material3Anim.qml`.
- `modules/MusicPlayer/MusicButton.qml` and `MusicField.qml` for music-specific controls.

Do not create a universal widget that erases module identity. Share a primitive only when two or more consumers have the same behavior and visual contract; preserve music-player typography/palette and feature-specific layout when they are intentionally distinct.

Use semantic `ServiceColors` roles for wallpaper-derived colors. Avoid literal hex colors in QML presentation code, use `Appearance`/`ServiceColors` rather than direct default reads, and do not assume text over a dynamic primary color should be black: use the matching content/on-color role. Calculated ratios, avatars/circles, visualization geometry and genuinely module-specific optical details can remain local rather than being forced into global tokens.

## Theme generation and assets

Wallpaper selection and detection feed Matugen. The Quickshell template is `matugen/templates/quickshell-colors.json`; Matugen emits `config/colors.json`; `Config.colors` provides the loaded JSON and `ServiceColors` translates it to QML-facing semantic roles. Preserve monochrome wallpaper behavior; do not hardcode a replacement accent or edit generated output as a permanent fix. Adjust the template or the appropriate runtime mapping.

Assets are grouped under `assets/` (`emojies`, `matugenPreview`, `notifs`, `omnibox`, `playerctl`, `profile`). Keep binary assets in their feature folder and update any consumers when moving them. `assets/profile/` may contain user-owned images; do not overwrite or delete user assets during refactors or tests.

`config/user.schema.json` and `config/UserConfigOptions.js` are generated artifacts. `config/colors.json` is generated theme output. Modify their sources/generators, not generated files directly.

## External integrations

| Integration | Current use | Expectations |
|---|---|---|
| Hyprland / `hyprctl` | Startup Lua, monitor/focus/workspace events, cursor/screens, keybind dispatch | Treat compositor state as external and fallible; validate JSON/command results and respond to monitor hotplug |
| Quickshell / Qt 6 | QML runtime, windows, `FileView`, `Process`, notifications and IPC | Use registered QML types and the installed Quickshell API; runtime-test QML changes |
| D-Bus / GDBus | Quickshell IPC, screen recorder signal, device/media services | Handle service disappearance and reconnect/failure; do not assume bus names always exist |
| PipeWire / Pulse-compatible tools | Audio state/volume/outputs (`wpctl`, `pactl`, `pamixer`), CAVA | Treat devices/default sinks as dynamic; refresh after topology changes |
| MPRIS / playerctl / mpv | Player discovery/control, last active player, local music playback | Handle multiple/disappearing players and process/socket failures |
| NetworkManager / nmcli | Network state and connection actions | Network may be unavailable or `nmcli` may fail; do not replace last-good state with fabricated success |
| BlueZ / Bluetooth | Device discovery/connectivity through Bluetooth service/tools | Device state is asynchronous; test no-adapter and radio-off cases |
| KDE Connect | Device discovery/pairing/actions and optional SSHFS | Optional service; report absence rather than breaking unrelated UI |
| Battery / brightness / power | UPower/system battery signals, `brightnessctl`, optional ASUS `asusctl` | Hardware support varies; optional commands must fail gracefully |
| Matugen / awww / image tools | Wallpaper application, palette generation, previews (`matugen`, `awww`, `magick`) | External commands can fail; retain last usable palette/preview and surface diagnostics |
| Clipboard / screenshots / QR | `wl-copy`, `wl-paste`, `cliphist`, `grim`, `grimblast`, `slurp`, `hyprpicker`, `qrencode`, `zbarimg` | These require a Wayland user session and may not exist on another desktop |
| Translation / lyrics / uploads | Google's unofficial translation endpoint, LRCLIB, public temporary upload hosts and Google Lens | Network/privacy-sensitive integrations; explain external transmission and never add secrets to logs |

The exact package list and installed scripts are defined by `install.sh`; feature dependencies and helper responsibilities are summarized in [scripts documentation](docs/scripts.md). Optional ASUS functionality is installed with `--asus`.

## Development and verification

There is no CMake, Make, npm or package manifest/build pipeline in this repository. Quickshell loads QML directly. The installer is for Arch and must not be used as a harmless build/test command.

### Checks available without a desktop session

From the repository root:

```bash
python3 scripts/generate-user-schema.py
node scripts/test-user-config.mjs
python3 -m json.tool config/user.json >/dev/null
python3 -m json.tool config/user.schema.json >/dev/null
for f in install.sh scripts/change-wallpaper scripts/ffu scripts/kdeconnect.sh \
  scripts/keyboard-switch scripts/music-scan scripts/playerctl-last-watcher \
  scripts/playerctl-wrapper scripts/screenshot scripts/wallpaper-cache; do
  bash -n "$f" || exit 1
done
sh -n scripts/music-tool
python3 -m py_compile scripts/generate-user-schema.py scripts/musictool.py scripts/run-shortcut scripts/wallpaper-color-detect
node --check scripts/test-user-config.mjs
git diff --check
```

The JSON Schema can additionally be checked with Python `jsonschema` (`Draft202012Validator.check_schema` and validation of `config/user.json`) when that package is installed. `workers/*.js` may begin with QML's `.pragma library`; strip that directive into a temporary copy before using Node syntax checks. Do not edit worker source just to satisfy Node's parser.

### Checks requiring the target desktop

- Launch with `qs` and inspect `qs log`.
- Use `qs ipc show` and relevant `qs ipc call` functions for feature smoke tests.
- Compile/load changed QML in the installed Quickshell runtime; `qmllint`/`qmlformat` availability depends on the system package.
- Check monitor changes, popup focus, rapid toggles, worker completion/cancellation, device disappearance/reconnect and process exit failures where relevant.
- For visuals, test multiple display scales, long labels, empty/loading/error states, bright/dark/monochrome wallpapers and animation disabled mode.
- For config changes, edit one v2 `user.json` field, confirm effective runtime behavior, malformed-file retention, and whether a targeted refresh/restart is required.

Logs: `qs log`, the terminal/session journal, and `journalctl --user -u playerctl-last-watcher.service` for the user player watcher. Do not claim QML runtime or visual checks passed when they were not run.

## Coding conventions

- **QML:** follow existing `pragma Singleton` and `qmldir` registration patterns. Keep `id` names local and readable; use existing typed properties where present. Prefer bindings and shared config accessors over copying fallback values into consumers. Avoid binding loops and avoid creating Processes/Timers in frequently-created delegates unless their lifecycle is clearly bounded.
- **JavaScript in QML:** files in `workers/` and `config/UserConfig.js` may use `.pragma library`; keep them compatible with the QML JS engine rather than assuming unrestricted Node/browser APIs. Keep worker messages structured and validate incoming data.
- **Lua:** `hypr/geno-dots.lua` owns compositor startup/keybindings and uses the existing `hl` API. Do not invent another global binding path inside QML.
- **Shell/Python:** quote paths, use arrays for command arguments where possible, check command exit status and validate external output. Do not interpolate user-controlled values into `sh -c`; prefer `Process.command` argument arrays.
- **Configuration:** `user.json` uses user-facing domain names; QML keeps canonical grouped `Config` accessors. Add settings through the generator allowlist only after wiring the actual consumer.
- **State:** avoid duplicating service-owned shared data. Keep view state local, share cross-view state in a service, and reject stale async replies when a request generation exists.
- **UI:** use `Appearance`, `ServiceColors`, `ComponentMaterial3Anim` and existing shared primitives. Avoid raw hex colors, one-off duplicate token maps and local animation catalogs.
- **Docs:** update the relevant feature/configuration/IPC/troubleshooting document when behavior or a user-visible command changes. Generated docs must be regenerated from their source.

## Safety and operational boundaries

Never run system-mutating actions without explicit user approval. This includes:

- `./install.sh` (installs packages, copies shell/config files, can move the existing Quickshell directory to a backup, installs scripts system-wide, configures Matugen and enables services).
- `sudo pacman`, AUR helper installs, package removals/updates or writes to `/usr/local/bin`.
- `systemctl enable/disable/start/stop` for system or user services, Bluetooth, ydotool or the player watcher.
- Power operations, logout/reboot/shutdown, changing active network/Bluetooth connections or altering monitor/compositor state.
- Commands that delete/overwrite `config/user.json`, user profiles, wallpaper/music libraries, caches or other files outside a controlled temporary test directory.
- `git reset --hard`, `git clean`, force pushes, history rewrites or discarding pre-existing user changes.

Use temporary directories and test fixtures. Preserve `.git` history and all existing user modifications in supplied worktrees. Never put tokens, credentials, personal paths or machine-specific device mappings in project docs or tests.

Privacy-sensitive behavior: translation submits text to an external Google endpoint; lyrics lookup sends track/search metadata to LRCLIB; reverse-image search uploads clipboard images to temporary public hosting; the Hyprland region-search shortcut uploads a screenshot region to a public host before opening Google Lens. Do not silently add upload behavior or log private clipboard/screen contents. See the privacy section of `README.md` and `docs/features.md` before modifying these flows.

## Troubleshooting

- **QML type not found:** check `qmldir` registration, import paths and the type's filename/casing.
- **IPC target missing:** run `qs ipc show`; check that the corresponding module instance exists in `shell.qml` and that its exported IPC target is declared.
- **Popup focuses the wrong item:** inspect `ServicePopupController` query/selection and focus token handling; avoid view-to-view state coupling.
- **Wrong screen/window placement:** use `ServiceScreens`; check Hyprland monitor event parsing and hotplug fallback.
- **Stale/wrong colors:** inspect the Matugen template, generated `config/colors.json`, `ServiceColors` source-key mapping and QML content/on-color role. Do not patch generated colors directly.
- **Config change ignored:** validate `config/user.json` against `config/user.schema.json`, check `qs log` for `Config` warnings, confirm the key is in the public allowlist/schema and confirm the consumer actually reads the corresponding API. Some process/cache consumers need a refresh.
- **Music library empty/stale:** check `Config.paths.musicDir`, scanner exit status and the music rescan IPC. A failed scan should not erase the last good index.
- **External tool absent:** identify whether the integration is optional; show unavailable/error state and retain last-known-good state instead of claiming success.
- **Worker result stale:** check request/generation identifiers and ensure previous requests cannot overwrite newer UI state.

Deeper instructions live in [configuration](docs/configuration.md), [IPC](docs/ipc.md), [scripts](docs/scripts.md) and [troubleshooting](docs/troubleshooting.md).

## Change checklist

Use judgment, but for a meaningful change verify the relevant points:

- **Module/view:** identify service owner; keep ephemeral state local; check open/close, focus, empty/error/loading states and multi-monitor placement.
- **Service/process:** check startup, missing executable, bad output, nonzero exit, timeout, service disappearance, cancellation, reconnect and cleanup; retain last-known-good state where appropriate.
- **Worker:** validate input, keep expensive work off the UI thread, handle errors, guard stale results and verify repeated/overlapping requests.
- **Animation:** use the semantic preset/feature API, preserve immediate action, test interruption/reversal and disable mode, stop hidden loops.
- **UI/token:** use the shared `Appearance`/`ServiceColors` roles and primitives, preserve feature identity, check dynamic contrast and different window/display sizes.
- **Configuration:** update default, Config accessor, actual consumer, public allowlist, generated schema, Settings labels and categories, validator tests and docs; test live reload in Quickshell.
- **External integration:** handle absent/disconnected service, failure exit code, malformed data, permissions and privacy implications.
- **Repository:** inspect the diff, run available tests/static checks, update docs, preserve user changes and do not run installers or system-mutating commands without approval.
