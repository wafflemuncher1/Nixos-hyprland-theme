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

## Rules

- **No endless animations on things that are always on screen.** An infinite animation redraws its whole window every frame. Popups had 90-second "orbit" drifts (frozen now). Pulses should be a few `loops`, or tied to a real state (`running: busy`).
- **Don't poll with a new bash process every second.** Each `Process` run starts bash (and maybe the 2,600-line `sakura` script). Prefer events: Hyprland events (`import Quickshell.Hyprland`, `Hyprland.rawEvent`), `inotifywait`, `FileView { watchChanges: true }`, or a long-running `-F/--follow` process. If you must poll, poll slowly and only while the thing is visible.
- **Build only what's visible.** Pages in Loaders (see [Settings app](settings-app.md)); popups are created on open by `Main.qml`.
- **Compile ahead.** Quickshell skips Qt's compile cache, so big popups are compiled in the background after login (`warmUp` in `Main.qml`, see [Architecture](architecture.md)).
- **Watcher scripts must time out** (`read -t`), or every shell restart leaves another copy running.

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
