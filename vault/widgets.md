---
title: Desktop widgets
date: 2026-12-13
tags: [sakura, widgets, qml]
---

# Desktop widgets

## Files

- `quickshell/Widgets.qml`: one Bottom-layer window (namespace `sakura-widgets`, blurred by a layer rule) that draws every widget, plus an Overlay-layer window for edit mode.
- `quickshell/widgets/`: `Card.qml` (glass card), `ClockWidget`, `NowPlayingWidget`, `LyricsWidget`, `WeatherWidget`, `CalendarWidget`, `StatsWidget`, `NotesWidget`.

## Data

Stored in `~/.config/hypr/settings.json` under `widgets`: `enabled`, `editing`, `look` (colors for all widgets), and `items` (each with `id`, `type`, `x`/`y` as screen fractions, `size` s/m/l, `opts`).

Colors: `root.mergeLook(opts)` puts the global `look` under the widget's own `opts`. A widget's own non-empty pick wins.

Data comes from the CLI:

- `sakura media`: playerctl.
- `sakura lyrics`: synced lyrics from lrclib.net, cached in `~/.cache/sakura/lyrics`.
- `sakura weather`: Open-Meteo, cached for 15 minutes.
- `sakura stats`: CPU, RAM, temperature, battery, disk.
- `sakura notes`: note and to-dos.

## Right-click menus (also drawn here)

`Widgets.qml` hosts every Sakura right-click menu, so they all look the same and close when you click anywhere else:

- **Desktop:** the widgets window is always up (even with no widgets) and catches right-clicks on the wallpaper.
- **Windows:** Super + right-click (a click, not a drag) runs `sakura window menu`, which finds the window under the mouse and sends the menu over IPC.
- **Dock:** right-clicking an icon sends its menu over IPC.

Open one yourself with `qs -p ~/.config/hypr/scripts/quickshell/Widgets.qml ipc call menu popup '<url-encoded json>'` (encode with `jq -rn --arg s "$json" '$s|@uri'` or `encodeURIComponent`). The function is `popup`, not `show`: `show` is a `qs ipc` command itself, so the qs command line ran that instead (see [Troubleshooting](troubleshooting.md)). Spec: `{x, y` (screen coords)`, place: cursor|above|left|right, title, items: [{t, icon, run: [argv] or runs: [[argv]...], danger, on, dim}, {sep: true}, {row, chips: [{t, on, run}]}]}`. Icon names are in `menuIcons`. Up/Down/Enter/Esc work.

## Edit mode

Super+Shift+W (`sakura widgets edit toggle`). Drag to move, S/M/L size, gear for options and colors, × to remove, bottom toolbar to add.

Related: [Appearance and styles](appearance.md), [Sakura CLI](sakura-cli.md), [Windows and the dock](windows.md)
