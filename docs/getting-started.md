# Getting started

## Requirements

- Arch Linux (other distros work if you install the [dependencies](scripts.md) yourself)
- Hyprland 0.55 or newer, configured in Lua
- A normal user account with `sudo`

## Install

```bash
git clone <your-repo-url> geno-dots
cd geno-dots
./install.sh
```

| Flag | Effect |
| --- | --- |
| `--asus` | Also installs `asusctl` for power profiles |
| `--no-deps` | Skips packages, only copies files and sets up services |

What the installer does, in order:

1. Installs the packages, adding `yay` first if you have no AUR helper.
2. Moves an existing `~/.config/quickshell` to `quickshell.backup-<date>` and copies the shell there.
3. Installs the scripts to `/usr/local/bin`.
4. Sets up Matugen: installs the color template and adds it to your Matugen config, backing up any file it changes.
5. Creates the wallpaper, music and recording folders.
6. Enables `playerctl-last-watcher`, `ydotool` and Bluetooth.

It copies `hypr/geno-dots.lua` to `~/.config/hypr/` only if the file isn't already there.

## Hook it into Hyprland

Add this line to `~/.config/hypr/hyprland.lua`:

```lua
require("geno-dots")
```

The file starts `awww-daemon`, the shell, `playerctld` and the clipboard watcher, and defines the keybinds. If your own config already starts any of these, remove one copy. Log out and back in.

## First-run checklist

1. [Set your profile picture, name and quote](personalization.md#profile-picture-name-and-quote).
2. [Add wallpapers](personalization.md#wallpapers-and-colors) and apply one with `SUPER + J`.
3. Put music in `~/Music` if you want the player.
4. Check the [monitor backlight and browser settings](configuration.md#settings-worth-checking).
5. Left-click the clock to open Settings.
6. Press `SUPER + F` for the omnibox and `SUPER + H` to see every keybind.

## Updating

```bash
cd geno-dots
git pull
./install.sh --no-deps
```

This replaces `~/.config/quickshell` and keeps the old one as a backup. Copy your `config/user.json` and `assets/profile/` back from that backup.
