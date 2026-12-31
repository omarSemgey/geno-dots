# Scripts and dependencies

## Scripts

The installer puts these in `/usr/local/bin`.

| Script | Purpose |
| --- | --- |
| `change-wallpaper <path> [0-3]` | Sets the wallpaper and regenerates colors |
| `wallpaper-cache thumbs\|palette` | Builds thumbnails and color previews |
| `wallpaper-color-detect <image>` | Detects monochrome wallpapers |
| `ffu` | Ranked file search for the omnibox |
| `music-scan <dir> <cache>` | Indexes music and covers |
| `music-tool <command> <file>` | Edits tags, filenames, saved lyrics and lyric timing |
| `playerctl-wrapper` | Media controls and metadata |
| `playerctl-last-watcher` | Tracks the last active player (systemd user service) |
| `keyboard-switch` | Next keyboard layout |
| `run-shortcut "SUPER + T"` | Sends a key combination through ydotool |
| `screenshot` | Region screenshot to the clipboard |

`scripts/kdeconnect.sh` stays inside the shell and is called from there. `music-tool` is a small launcher for `scripts/musictool.py`, which also stays inside the shell.

`workers/` holds the JavaScript that does the heavy parsing and searching off the UI thread.

## Tools

- **Hyprland and system:** hyprctl, systemctl, journalctl, loginctl, busctl, dbus-send, dbus-monitor, xdg-open, notify-send
- **Network:** nmcli, ip, ping, curl, kdeconnect-cli, sshfs
- **Audio and media:** wpctl, pactl, pamixer, playerctl, mpv, ffmpeg, ffplay, cava, wf-recorder
- **Clipboard and capture:** wl-copy, wl-paste, cliphist, grim, grimblast, slurp, hyprpicker, gdbus
- **Images and theming:** matugen, awww, magick, qrencode, zbarimg
- **Hardware:** brightnessctl, asusctl (optional), sensors, nvidia-smi (optional)
- **Settings file dialogs (optional):** kdialog or zenity
- **Other:** aspell, jq, fd, python (with mutagen), kitty, zsh
