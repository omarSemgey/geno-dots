# Troubleshooting

Start with the log. Run `qs log`, or stop the shell and start it in a terminal with `qs kill; qs`.

| Problem | What to check |
| --- | --- |
| Shell doesn't start | `qs log`, and that `require("geno-dots")` is in `hyprland.lua` |
| Icons are boxes | `fc-list \| grep "Material Design Icons"` |
| Profile picture is blank | The path in `paths.profileImage` exists; restart the shell |
| A setting does nothing | `jq . config/user.json`, schema version 2, the correct key in `config/user.schema.json`, and `qs log` for ignored/invalid-key warnings |
| Browse does nothing in Settings | Install `kdialog` or `zenity` |
| Wallpaper doesn't change | `pgrep awww-daemon`, then run `change-wallpaper <file>` in a terminal |
| Colors don't change | `~/.config/matugen/config.toml` has the `quickshell` template block |
| "Translation failed" | Your connection or a rate limit; try again later or change VPN |
| Spelling shows nothing | `echo helo \| aspell -a -d en_US` |
| File search is empty | `ffu yourfile` in a terminal |
| Tags or lyrics won't save | `music-tool read <song>` should print JSON; check that `mutagen` is installed |
| Lyrics are early or late | Use the Timing tab in the song's lyrics |
| Wrong or missing lyrics | Search by hand or add your own from the song's lyrics |
| Media info is stale | `systemctl --user status playerctl-last-watcher` |
| Keybind viewer is empty | `paths.keybindsConfig` resolves to an existing Lua file and binds have descriptions |
| Running a bind from the viewer fails | `systemctl --user status ydotool` and access to `/dev/uinput` |
| Notifications don't appear | Another notification daemon is running, or do not disturb is on |
| Brightness does nothing | `brightnessctl -l` and `paths.monitorBacklights` (output name → backlight device name) |
