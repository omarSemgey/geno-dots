# Personalization

Most settings live in `~/.config/quickshell/config/user.json`. The shell watches its config files, so changes normally apply when you save. If something doesn't update, restart with `qs kill; qs -d`.

## Profile picture, name and quote

They appear on the profile card at the top of the control center (`SUPER + X`).

**Picture, the easy way:** save your image over the default file.

```bash
mkdir -p ~/.config/quickshell/assets/profile
cp ~/Pictures/me.png ~/.config/quickshell/assets/profile/profile.png
```

**Picture, from anywhere:** point the config at your file instead.

```json
"paths": {
  "profileImage": "~/Pictures/me.png"
}
```

A square image works best, since it is cropped to fill a rounded frame. Animated GIFs play too. To use a GIF, set its path in `profileImage` rather than renaming it to `.png`. If you overwrite a picture while the shell is running, restart it to reload the image.

**Name and quote:** edit these two keys inside `controlCenter`.

```json
"controlCenter": {
  "profileName": "Your name",
  "profileQuote": "Your quote"
}
```

Edit the values in the existing blocks rather than pasting a second `paths` or `controlCenter` block.

## Wallpapers and colors

1. Put images (`jpg`, `jpeg`, `png`, `webp`, `avif`, `bmp`, `svg`) directly in `~/Pictures/wallpapers`. Subfolders are not scanned for thumbnails.
2. Open the selector with `SUPER + J`.
3. Browse with ←→. Press ↑ to choose between color variants of the same picture.
4. Press Enter. The wallpaper changes with a transition and the whole shell is recolored.

Mostly grey images get a monochrome scheme automatically.

How it works: `change-wallpaper` runs Matugen, which fills `matugen/templates/quickshell-colors.json` and writes the result to `config/colors.json`. Don't edit `colors.json` by hand; edit the template if you want a different color mapping.

To force one transition type (`grow`, `outer`, `wipe`, `wave`, `center`):

```bash
TRANSITION=wave change-wallpaper ~/Pictures/wallpapers/example.jpg
```

## Fonts

- `appearance.fontFamily` sets the interface font (default: Inter).
- `appearance.materialIconFont` must stay a Material Design Icons font, or icons turn into boxes.
- The now playing view uses **Instrument Serif** and **Hanken Grotesk**. The installer does not add these two. Download them from Google Fonts into `~/.local/share/fonts` and run `fc-cache -f`, or change `titleFont` and `bodyFont` under `player.nowPlaying`.

## Sounds

Replace the files in `assets/notifs/`, or set `notifDefaultSound`, `notifInternetOnSound` and `notifInternetOffSound` under `paths`.

## Music

Set `musicDir` in `config/paths.json` if your library isn't in `~/Music`. `mp3`, `flac`, `wav`, `m4a`, `ogg`, `opus` and `aac` are indexed. After adding files, press the refresh button in the track list or run `qs ipc call music rescan`.

To use your own lyrics, put a `.lrc` file next to the song with the same name (`song.opus` and `song.lrc`), or add them from the [track list](features.md#lyrics).
