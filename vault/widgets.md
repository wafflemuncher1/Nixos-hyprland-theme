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

## Edit mode

Super+Shift+W (`sakura widgets edit toggle`). Drag to move, S/M/L size, gear for options and colors, × to remove, bottom toolbar to add.

Related: [Appearance and styles](appearance.md), [Sakura CLI](sakura-cli.md)
