---
title: Appearance and styles
date: 2026-12-13
tags: [sakura, appearance, styles, cursor]
---

# Appearance and styles

## Where each setting lives

| Setting | Stored in | Command |
|---|---|---|
| Window gaps, borders, rounding, blur, opacity, dim, shadow, animations | `sakura.json` `.ui.look` -> `~/.config/hypr/sakura-look.conf` | `sakura look set` |
| Main color (wallpaper or accent), color mood | `sakura.json` `.ui.theme` | `sakura theme` |
| Bar colors, bar opacity, bar position, dock | `~/.config/hypr/settings.json` | `sakura ui set bar.opacity 0.75` etc. |
| Widget colors for all widgets | `settings.json` `.widgets.look` | `sakura widgets look textColor/accentColor/bg <v>` |
| Cursor | `sakura.json` `.ui.cursor` -> `sakura-cursor.conf` | `sakura cursor` |
| Interface size | `settings.json` `uiScale` | `sakura ui set uiScale 1.1` |
| Window style (tiling or free) | `sakura.json` `.ui.windows` -> `~/.config/hypr/sakura-windows.conf` | `sakura window style free` |

## Styles

A style is a JSON file: `sakuraStyle: 1`, `name`, `description`, then optional `look`, `theme`, `bar`, `dock`, `widgets`, `cursor` sections.

- Built-in: `config/styles/`. User-saved: `~/.config/sakura/styles/`.
- `sakura style apply <id|file>` applies every section, then stores the name in `.ui.style` so the app can mark it with a check.
- `sakura style save "Name"` captures the current look, theme, bar, dock, widget look and cursor.
- `export` writes a shareable file to Downloads; `import` reads one.
- Applying widget colors (from a style or the Appearance page) clears per-widget colors so the change shows everywhere.

## Cursor

Built from SVGs in `config/cursors/sakura` with `rsvg-convert` + `xcursorgen` into `~/.local/share/icons/Sakura-Cursors-<fill>-<outline>`. Takes about 6 seconds. Applied with `hyprctl setcursor` and gsettings. Installed themes and imported archives (.zip / .tar.gz) also work.

Related: [Settings app](settings-app.md), [Desktop widgets](widgets.md), [Sakura CLI](sakura-cli.md), [Windows and the dock](windows.md)
