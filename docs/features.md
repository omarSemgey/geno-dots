# Features

Keys listed here work while the panel is open. Escape closes popups. Global keybinds are at the [bottom](#default-keybinds).

## Bar

| Item | Mouse actions |
| --- | --- |
| Workspaces | Click to switch, scroll to cycle |
| Clock | Left click: settings. Right click: omnibox |
| Volume | Scroll: change. Left click: mute. Right click: audio mixer |
| Microphone | Click: mute |
| Brightness | Scroll: change. Click: toggle lowest brightness |
| Language | Click: next keyboard layout |
| Media | Previous, play/pause, next |
| Network, Bluetooth, KDE Connect | Click: open their panel |
| Tray | Left click: activate. Right click: menu |

The network panel lists and connects to Wi-Fi and can show a QR code for sharing the network. The Bluetooth panel toggles the adapter and scans for devices. The KDE Connect panel pairs devices and runs actions on them; pair the KDE Connect app on your phone first.

## Settings

Left-click the clock. Change any supported setting from the UI: see [Settings and configuration](configuration.md). Escape or a click outside closes it.

## Omnibox

`SUPER + F`. It opens in app mode. **Tab** moves to the next mode, **Shift+Tab** to the previous one, in this order: Apps, Calculator, Files, Converter, Web, Terminal, QR. Use ↑↓ to select and Enter to run.

### Apps
Type part of a name. Names that start with your text rank first.

### Calculator
Supports `+ - * / % ^` and parentheses, for example `(12.5 + 3) * 2^4`.

### Files
Uses the `ffu` script to search your home folder.

| Query | Finds |
| --- | --- |
| `report` | Files and folders named like it |
| `dir projects` | Folders only |
| `file notes` | Files only |
| `~/code main` | `main` inside `~/code` |

### Converter
Converts data sizes, with 1024-based units: `1.5 gb to mb`, `800 mbit in mb`. You can use `to`, `in`, `as`, `->` or `=`.

### Web
An address opens directly and anything else is searched. Change the engine with `modules.omnibox.webSearchUrl` in `config/user.json`; `{}` is replaced by your query. With an image copied, press **Ctrl+V** for a reverse image search. This uploads the image to a public host; Settings can turn it off.

### Terminal
Runs the command in kitty with your zsh setup and leaves the shell open.

### QR
Copy an image of a QR code, then press **Ctrl+V** or Enter to read it and act on the result.

## Translator

`SUPER + Space`.

- **Translate:** type and press Enter. The source language is detected automatically. The popup closes and the result appears on screen. Long results are cut after two lines.
- **Languages:** set them in Settings → Popups → Translator, using language codes such as `en`, `ar`, `fr`, `de`, `es` or `tr`. **Arabic translates to** (default `en`) applies when the text is in Arabic script; **Other text translates to** (default `ar`) applies to everything else.
- **Spelling:** press Tab and type your best guess. Suggestions appear as you type and work offline. Pick with ↑↓ and press Enter to copy.

Translation needs internet and uses an unofficial Google endpoint, which can rate-limit you. Only English spelling is installed.

## Control center

`SUPER + X`. Shows your [profile card](personalization.md#profile-picture-name-and-quote), quick toggles (including VPN and screen recording), system stats, the current media, notification history, and audio output and power profile menus. The VPN button works with VPN connections already saved in NetworkManager. Power profiles need `asusctl`.

## Notifications

The shell is the notification daemon, so don't run another one (mako, dunst). Popups can be swiped away, and history stays in the control center. Toggle do not disturb with `qs ipc call dnd toggle`.

## Music player and now playing

`SUPER + M` opens the player on this monitor, `SUPER + ALT + M` toggles it for the other one, and `SUPER + N` opens now playing.

| Key | Action |
| --- | --- |
| Space | Play/pause |
| ←→ / ↑↓ | Seek / volume |
| N / P | Next / previous |
| S or Shift / R | Shuffle / repeat |
| 0 | Restart the track |
| Tab | Open the track list |
| Q | Close |

### Track list

Type to search, pick with ↑↓ and press Enter to play. Escape goes back or closes the list.

- **Refresh** (button in the search bar): rescans the library without stopping playback.
- **Order:** shuffle, name or date modified, ascending or descending (Settings → Modules → Music). Refresh re-lists in that order.
- **Reorder:** drag the handle at the left of a song. The handle is hidden while searching, and your order lasts until you shuffle, refresh or restart the shell.
- **Three dots:** opens **Edit tags** or **Lyrics** for that song.

### Edit tags

Change the filename and tags, or add a new tag, then press Save. The file extension stays the same. MP3 and M4A accept only common tag names.

### Lyrics

Synced lyrics are looked up on lrclib.net automatically for songs up to 6 minutes. A `.lrc` file next to a song, with the same name, is used instead of the online result.

| Tab | What it does |
| --- | --- |
| Search | Searches lrclib.net. Picking a result saves it as the song's `.lrc` |
| Add my own | Paste lyrics or load a file. Text without timestamps is spread evenly over the song, so it won't be in time |
| Timing | Shows the lyrics earlier or later, in seconds or milliseconds, for that song only |

**Remove saved lyrics** deletes the `.lrc` and goes back to the online result. **Remove auto lyrics** hides the online result for that song, and **Allow auto lyrics** brings it back. Timing offsets are kept between restarts in `~/.local/state/quickshell-player/offsets.json`.

## Clipboard history

`SUPER + V`. ↑↓ and Enter copy an entry, including images. Use **Delete clipboard items** to switch to delete mode. History comes from `cliphist`, so copied passwords are stored too.

## Emoji picker

`SUPER + .` Type to search, then press Enter to copy. Recent emojis are remembered.

## Wallpaper selector

`SUPER + J`.

| Key | Action |
| --- | --- |
| ←→, PageUp/PageDown, Home/End | Browse |
| ↑ or Tab | Choose a color variant |
| Type / Backspace | Filter by name |
| Enter | Apply |
| Delete | Delete the file (asks first) |

## Screen recorder

`SUPER + R` starts and stops. It records the focused monitor with your output audio (not the microphone), scaled to 1280 px wide by default (width, quality and speed are settings), into `~/Videos/wf-recorder`. The finished file is copied to the clipboard.

## Systemd manager

`SUPER + I`. Browse units, newest activity first, and read their logs.

| Key | Action |
| --- | --- |
| Tab | Switch user/system units |
| Enter | Refresh logs |
| Ctrl+R | Refresh units |
| Ctrl+F / Ctrl+G | Log filter / state filter |
| Ctrl+T | Time format |
| Ctrl+Shift+C | Copy visible logs |

## Other panels

- **Keybind viewer** (`SUPER + H`): search your binds and press Enter to run one. It reads `hl.bind(...)` lines that have a `description`.
- **Audio mixer** (`SUPER + Y`): volume and mute per application.
- **Power menu** (`SUPER + `` ` ``): sleep, shut down or restart. Arrows and Enter.
- **OSDs:** volume, brightness, mic, keyboard layout, media, translation and recording.

## Default keybinds

Defined in `hypr/geno-dots.lua`. Edit that file to change them.

| Keys | Action |
| --- | --- |
| `SUPER + space` | Toggle translator |
| `SUPER + y` | Toggle volume mixer |
| `SUPER + j` | Toggle wallpaper selector |
| `SUPER + v` | Toggle clipboard history |
| `SUPER + f` | Toggle omnibox |
| `SUPER + x` | Toggle control center |
| `SUPER + h` | Toggle keybinds hint |
| `SUPER + period` | Toggle emoji picker |
| `SUPER + m` | Toggle music player in the same monitor |
| `SUPER + ALT + m` | Toggle music player on the other monitor |
| `SUPER + n` | Toggle now playing |
| `SUPER + i` | Toggle systemd module |
| `SUPER + Return`, `SUPER + KP_Enter` | Toggle bar |
| `XF86Launch2`, `SUPER + grave` | Toggle power module |
| `SUPER + p` | Take area screenshot |
| `F10` | Screenshot active monitor |
| `SUPER + SHIFT + p` | Take area screenshot and search it on google |
| `SUPER + R`, `XF86Launch1` | Toggle screen recording |
