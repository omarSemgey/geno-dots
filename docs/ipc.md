# IPC commands

Call them with `qs ipc call <target> <function>`. `qs ipc show` lists what's live.

## Toggles

```bash
qs ipc call omnibox toggle
qs ipc call translator toggle
qs ipc call clipboard toggle
qs ipc call emojies toggle
qs ipc call controlcenter toggle
qs ipc call audiomixer toggle
qs ipc call systemd toggle
qs ipc call keybinds toggle
qs ipc call wallpaperSelector toggle
qs ipc call matugenPreview toggle
qs ipc call powermenu toggle
qs ipc call settings toggle
qs ipc call bar toggle
qs ipc call music toggle
qs ipc call nowplaying toggle
qs ipc call kdeconnect toggle
qs ipc call dnd toggle
```

## Everything else

| Target | Functions |
| --- | --- |
| `translator` | `translate "<text>"` |
| `music` | `toggleHere`, `show <screen>`, `hide`, `playpause`, `next`, `prev`, `shuffle`, `rescan` |
| `nowplaying` | `show <screen>`, `hide` |
| `systemd` | `show`, `hide`, `refresh` |
| `powermenu` | `open`, `close` |
| `settings` | `open`, `close` |
| `dnd` | `enable`, `disable`, `status` |
| `kdeconnect` | `ring`, `ping` |

Example, translating copied text:

```bash
qs ipc call translator translate "$(wl-paste -n)"
```
