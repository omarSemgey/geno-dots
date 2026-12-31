# Personalization

Most settings live in `~/.config/quickshell/config/user.json`. It is a sparse JSON override file: change only the keys you need, and keep each group in a single object. The shell watches its configuration files, so values used by live QML bindings normally update when you save. A resource or service that initializes once may need a targeted refresh or restart; see [configuration](configuration.md).

## Profile picture, name and quote

The profile card is at the top of the Control Center (`SUPER + X`).

**Picture, the easy way:** replace the default image:

```bash
mkdir -p ~/.config/quickshell/assets/profile
cp ~/Pictures/me.png ~/.config/quickshell/assets/profile/profile.png
```

**Picture, from anywhere:** set `paths.profileImage` in `user.json`:

```json
{
  "paths": { "profileImage": "~/Pictures/me.png" }
}
```

A square image works best because it is cropped to fill a rounded frame. Animated GIFs can also be used. Replacing an image at the same path may require reopening the affected view or restarting the shell to reload the image source.

**Name and quote:** set `ui.controlCenter.profileName` and `ui.controlCenter.profileQuote`:

```json
{
  "ui": {
    "controlCenter": {
      "profileName": "Your name",
      "profileQuote": "Your quote"
    }
  }
}
```

Merge this into the existing file; do not add a duplicate `ui` key.

## Wallpapers and colors

1. Put images (`jpg`, `jpeg`, `png`, `webp`, `avif`, `bmp`, `svg`) directly in the configured wallpaper directory. Subfolders are not scanned for thumbnails.
2. Open the selector with `SUPER + J`.
3. Browse with ←→. Press ↑ to choose between color variants of the same picture.
4. Press Enter. The wallpaper changes with a transition and the shell palette is regenerated.

Mostly grey images get a monochrome scheme automatically. The pipeline is wallpaper selection → Matugen → `matugen/templates/quickshell-colors.json` → generated `config/colors.json` → `ServiceColors` → QML. Do not edit `config/colors.json` by hand. Change the wallpaper or deliberately edit the Matugen template when changing the generated color mapping.

To force a transition type (`grow`, `outer`, `wipe`, `wave`, `center`):

```bash
TRANSITION=wave change-wallpaper ~/Pictures/wallpapers/example.jpg
```

## Fonts

- `appearance.fontFamily` sets the main interface font (default: Inter).
- `appearance.materialIconFont` must point to a compatible Material Design Icons font or icon glyphs may render as boxes.
- `appearance.typography` contains the public shared roles `titleLarge`, `titleMedium`, `bodyLarge`, `bodyMedium`, `bodySmall` and `labelSmall`. The complete role catalog stays in the internal defaults.
- The Now Playing view has its own deliberate type pairing. Change `modules.musicPlayer.titleFont` and `modules.musicPlayer.bodyFont` to use other installed fonts.

## Sounds

Replace the files in `assets/notifs/`, or set `paths.notifDefaultSound`, `paths.notifInternetOnSound` and `paths.notifInternetOffSound` in `user.json`.

## Music

Set `paths.musicDir` if your library is not in `~/Music`. The configured home-relative path is expanded before the scanner starts. Supported indexed formats include `mp3`, `flac`, `wav`, `m4a`, `ogg`, `opus` and `aac`. After changing the library location or adding files, use the track-list refresh control or run:

```bash
qs ipc call music rescan
```

To use your own lyrics, put an `.lrc` file next to the song with the same base name (for example `song.opus` and `song.lrc`), or add lyrics from the [track list](features.md#lyrics).

## Motion and density

Motion uses semantic presets rather than a separate duration for every component. Override only what you need in `appearance.animation`:

```json
{
  "appearance": {
    "animation": {
      "enabled": true,
      "presets": {
        "micro": { "duration": 85 },
        "spatial": { "duration": 250, "easing": "OutCubic" }
      }
    }
  }
}
```

The preset names are `instant`, `micro`, `quick`, `standard`, `emphasized`, `spatial`, `crossfade`, `ambient` and `continuous`. Durations are milliseconds. Supported easing names and Bézier curve shape are defined in the Settings panel under **Look → Animations**. Set `appearance.animation.enabled` to `false` to disable shell motion globally without delaying user actions.

For shared density, change `appearance.spacing` or `appearance.radius`. To adjust text roles, use `appearance.typography`. Component-level dimensions are grouped under `ui`, `bar` and `modules`; they feed the shared `Appearance.ui` token facade where applicable.

All of this can also be changed in the [Settings panel](configuration.md).
