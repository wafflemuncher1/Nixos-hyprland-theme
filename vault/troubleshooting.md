---
title: Troubleshooting
date: 2026-12-13
tags: [sakura, bugs]
---

# Troubleshooting

Bugs we already hit. Check here before debugging something that looks familiar.

## Quick commands for Zane

- Hyprland config errors: `hyprctl configerrors`
- Rebuild log: `sakura log` (or `$XDG_RUNTIME_DIR/sakura/rebuild.log`)
- Restart the shell: `pkill quickshell; ~/.config/hypr/scripts/qs_manager.sh close` (the watchdog brings it back)
- See why one part won't load: `pkill -f Widgets.qml; qs -p ~/.config/hypr/scripts/quickshell/Widgets.qml` (same for `Dock.qml`, `TopBar.qml`...). The `ERROR` lines say what's wrong.

## Fixed bugs

| Symptom | Cause | Fix |
|---|---|---|
| App search showed no apps | A killed `Process` drops its callback | `Cmd` queues the newest request instead of killing |
| Dock or bar vanished when moved to another side | Layer anchors changed live | Read side/position once at startup, `Quickshell.reload` on change |
| Dock: `required property var modelData` clash | Window already has `modelData` | Read `dock.items[index]` |
| Chrome not pinning | Desktop id is `com.google.Chrome` | Alias + `pinMap` |
| `libvirtd` failed: TPM unseal, then "Encrypted file too short" | Bad libvirt secret key | Self-healing `sakura-libvirt-key` script remakes it with the host key |
| Rebuild reported as failed though it switched | Exit 4 from a failed unit | Return 100 = "Applied, but X didn't start" |
| Lid setting needed a reboot | logind only reads config at start | Runtime drop-in in `/run/systemd/logind.conf.d` + HUP |
| Config changes not showing after rebuild | `rsync --update` skipped newer-looking files | Plain `rsync -a` |
| `$active_border` errors in `hyprctl configerrors` | Colors file missing on first run | Source `colors*.conf` + fallback values in `variables.conf` |
| `boot.initrd.systemd.enable` eval error | Option removed in this nixpkgs | Removed it |
| Neovim treesitter error on start | `nvim-treesitter.configs` gone in new versions | `pcall` + fall back to `vim.treesitter.start` |
| `sakura style apply sakura` said "not a style file" | A file named `sakura` in the current folder was read as a path | Look up style ids before paths |
| Git merge blocked by local `sakura.json` changes | Zane's settings uncommitted | Install command commits first |
| Widgets, desktop right-click and dock menus all gone; log says `NotesWidget is not a type` | A comment with `{` above the imports in `Widgets.qml`. Quickshell stops reading imports at the first line containing `{`, so `import "widgets"` was skipped | Never put `{` above the imports in a QML file, comments included (check in [Testing](testing.md)) |
| Gear, dock and window right-click menus did nothing ("The following argument was not expected") | The IPC function was named `show`, which is also a `qs ipc` command, so the qs command line ran its own `show` | Renamed to `popup`. Never name an IpcHandler function `show`, `call`, `prop`, `get`, `set`, `wait`, `listen`, `list`, `kill`, `log` or `msg`. The menu is also sent URL-encoded to be safe with `{a,b}` |
| Dock still vanished before you could click an icon | Its hover handler sat on a sibling under the icons; the icons' own hover hid the mouse from it | One `HoverHandler` on the common parent (`stage`) |
| Everything slow, load 4-5 but little CPU use | No swap on a 6 GB laptop; memory full | zram swap in `configuration.nix` (see [Performance](performance.md)) |
| Dozens of `dbus-monitor` / several `bluetoothctl` running | Watchers left waiting forever after shell restarts; Bluetooth scan piped from `sleep infinity` | Timeouts, self-stopping scan, cleanup at login and top-bar restart |
| Settings slow to open | Every page was built on open (~2,550 items), and the first open after login compiled the whole 6,500-line file | Pages build only when opened (Loaders); popups are compiled in the background after login (see [Architecture](architecture.md)) |
| Task Manager hung on load | `property var data` on the root Item clashes with Item's built-in `data` | Renamed to `info`; never reuse built-in names |
| Dock popped up then vanished; right-click menu closed before you could use it | Hover area followed the slide animation; menu closed on a timer | Fixed hover area + grace period; menus moved to `Widgets.qml` and close on an outside click |

Related: [Testing](testing.md), [Architecture](architecture.md)
