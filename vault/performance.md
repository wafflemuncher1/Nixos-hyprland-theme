---
title: Performance
date: 2026-12-14
tags: [sakura, performance]
aliases: [speed, slow, smooth]
---

# Performance

The laptop is a 4-thread Ryzen 3 3250U with an integrated GPU and 6 GB RAM, so every always-on cost shows.

## Measure first

`sakura debug speed` prints: free RAM and load, how much memory Quickshell uses, how long common `sakura` commands take, a timeline of opening Settings (from the shell log's `sakura-timing` marks in `Main.qml` and `SakuraSettings.qml`), the busiest processes while idle, and whether the warm-up ran. Ask Zane to paste it before guessing.

## First real numbers from the laptop (Dec 14)

- 1.2 GB free of 6 GB (Chrome 3.9 GB), **no swap at all**, load 4-5 with little CPU busy: memory thrashing. Fixed with zram (`zramSwap` in `configuration.nix`, 50% of RAM, zstd, swappiness 100).
- `qs_manager.sh` took ~1 s before Main even got an open request (five `pgrep -f` scans first). Now the request goes out first and the watchdog runs in the background with one `pgrep`: ~14 ms on the server.
- Leaks: 37 `dbus-monitor` (Bluetooth watcher and the top bar's music watcher, left waiting forever after each shell restart) and 4 `bluetoothctl` (Network popup scan piped from `sleep infinity`). Watchers now time out, the scan stops after a minute, and leftovers are cleared at login and whenever the top bar has to be restarted.
- Opening Settings once Main had the request: ~230 ms. Quickshell itself: 5 processes, ~780 MB.
- After zram and the launcher fix: open request 977 ms -> 37 ms, Settings ready 269 ms after the click, `sakura` commands about 2x faster. Still 4 `bluetoothctl`: the Network popup's `bluetooth_panel_logic.sh` called `bluetoothctl` with no time limit (it can hang forever when bluetoothd is slow); every call now has a `timeout`. `sakura debug speed` now shows real orphans (helpers whose Quickshell parent is gone, with age and parent) and what the load number is made of (running vs waiting on disk).

## Rules

- **No endless animations on things that are always on screen.** An infinite animation redraws its whole window every frame. Popups had 90-second "orbit" drifts (frozen now). Pulses should be a few `loops`, or tied to a real state (`running: busy`).
- **Don't poll with a new bash process every second.** Each `Process` run starts bash (and maybe the 2,600-line `sakura` script). Prefer events: Hyprland events (`import Quickshell.Hyprland`, `Hyprland.rawEvent`), `inotifywait`, `FileView { watchChanges: true }`, or a long-running `-F/--follow` process. If you must poll, poll slowly and only while the thing is visible.
- **Build only what's visible.** Pages in Loaders (see [Settings app](settings-app.md)); popups are created on open by `Main.qml`.
- **Compile ahead.** Quickshell skips Qt's compile cache, so big popups are compiled in the background after login (`warmUp` in `Main.qml`, see [Architecture](architecture.md)).
- **Watcher scripts must time out** (`read -t`, `timeout N`), or every shell restart leaves another copy running. Never pipe from `sleep infinity`.
- **Launch scripts do the user-visible part first** and slow bookkeeping in the background.

## Done so far (Dec 2026)

| Change | Before | After |
|---|---|---|
| Settings pages built on open | ~2,550 items | ~210 |
| First Settings open after login | full compile (~3.4 s server) | ~90 ms after warm-up |
| Settings entrance animation | ~1.6 s | ~0.3 s |
| Dock updates | `hyprctl` every 0.9 s | on Hyprland window events (+5 s safety poll) |
| Top bar recording check / update check | bash every 0.5 s / 2 s | 1.5 s / 15 s |
| Notification DND check | every 1 s | every 3 s |
| Now-playing check (nothing playing) | every 1 s | every 3 s |
| Popup background drifts, update pulse | forever | still / 3 pulses |
| Keyboard watcher copies after restarts | piled up (6 seen) | each dies within 60 s |

Related: [Architecture](architecture.md), [Settings app](settings-app.md), [Testing](testing.md)
