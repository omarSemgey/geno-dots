# geno-dots

A Quickshell desktop shell for Hyprland, written in QML. One omnibox for almost everything, a translator with spelling help, wallpaper-driven colors, and Material 3 motion.

<!-- ![geno-dots](docs/preview.png) -->

## Highlights

- **Omnibox:** apps, calculator, files, unit conversion, web, terminal and QR
- **Translator:** configurable target languages with automatic source detection (Arabic ⇄ English by default), plus offline English spelling suggestions
- **Settings panel:** change the shell from the UI, with search, live reload and file pickers. Click the clock
- **Bar, control center, notifications and OSDs**
- **Music player** with a reorderable queue, tag editor, synced lyrics with per-song timing, and a now playing view
- **Wallpaper selector** that recolors the whole shell
- **Tools:** clipboard history, emoji picker, audio mixer, systemd manager, keybind viewer, screen recorder, power menu

There's no lock screen on purpose. Use `hyprlock` or whatever you like.

## Install (Arch Linux)

Needs Hyprland 0.55 or newer with a Lua config.

```bash
git clone https://github.com/omarSemgey/geno-dots.git geno-dots
cd geno-dots
./install.sh          # add --asus for ASUS power profiles
```

The installer adds the packages (bootstrapping `yay` if you have no AUR helper), copies the shell to `~/.config/quickshell` after backing up what's there, installs the scripts to `/usr/local/bin`, sets up Matugen and enables the user services.

Then add this to `~/.config/hypr/hyprland.lua` and log in again:

```lua
require("geno-dots")
```

## Documentation

- [Getting started](docs/getting-started.md): install, first run, updating
- [Personalization](docs/personalization.md): profile picture, wallpapers, fonts, sounds
- [Features](docs/features.md): every panel, key and mouse action
- [Settings and configuration](docs/configuration.md): the Settings panel and the `user.json` file behind it
- [IPC commands](docs/ipc.md)
- [Scripts and dependencies](docs/scripts.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Agent guide](AGENTS.md): architecture, state ownership, development workflow and safe change practices

## Privacy

- Translation sends your text to Google's unofficial endpoint.
- Reverse image search **uploads your clipboard image to a public host** (catbox.moe, with tmpfiles.org, uguu.se and 0x0.st as fallbacks). You can turn this off or choose the hosts in Settings → Popups → Omnibox.
- The `SUPER + SHIFT + P` bind uploads the selected area to uguu.se and opens it in Google Lens.
- The connectivity check pings 1.1.1.1 and 8.8.8.8.
- Lyrics are looked up on lrclib.net using the song's title and artist, or whatever you type in the lyrics search.
