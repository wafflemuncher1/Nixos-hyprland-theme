---
title: Sakura CLI
date: 2026-12-13
tags: [sakura, cli]
aliases: [sakura command]
---

# Sakura CLI

Source: `modules/sakura-cli.sh`, installed as `sakura`. `sakura help` prints the full list. The settings app and the bar call it for everything, so new features start here.

## Commands by area

| Area | Commands | Live or rebuild |
|---|---|---|
| Apps | `apps` (list, add, remove, search), `startup`, `dock` (pin, unpin, usage) | apps: rebuild; startup and dock: live |
| Rebuild | `rebuild`, `rebuild-status`, `log`, `rollback`, `generations`, `update`, `clean` / `gc`, `status`, `save` | n/a |
| Look | `look get / set / reset`, `theme`, `ui`, `style`, `cursor`, `widgets` | live |
| Windows | `window minimize / restore / maximize / close <address>`, `window menu` (Super + right-click), `window click` (Super + double-click), `window style tiling / free` | live |
| Debug | `debug speed` (timings, busiest processes, Settings open timeline) | n/a |
| Menus & tasks | `menu start` (quick menu: right-click the gear), `tasks list / perf / end [--force] <pid>... / open` (Task Manager, Ctrl+Shift+Esc) | live |
| System | `timezone`, `language`, `display`, `power` (incl. lid), `input`, `keys`, `game` | language: rebuild; others: live |
| Network | `net` (vpn, dns, tor, tailscale, mac), `vpn-scan`, `secrets` | live through `sakura-net` |
| Data for widgets | `media`, `lyrics`, `weather`, `stats`, `notes` | n/a |
| Other | `markets`, `coins`, `phone`, `profile`, `specs`, `sysinfo`, `open <page>`, `setup`, `welcome`, `version` | |

## Patterns to follow when adding a command

- Validate every value (`int_in`, regex checks) and fail with `die "plain English message"`. The settings app shows that message as a toast, so write it for a normal person.
- Edit JSON with the `json_edit` / `widgets_save` helpers (jq), never with sed.
- Anything that needs root goes through `sakura-net` with a fixed job name. Never `sudo` arbitrary input.
- Use `${VAR:?}` in any `rm` so an empty variable can't delete the wrong thing.
- Keep it `shellcheck -S warning` clean.
- Bump `SAKURA_VERSION` for big changes.

## Look keys (`sakura look set <key> <value>`)

`gaps_in` 0-30, `gaps_out` 0-60, `border_size` 0-8, `rounding` 0-30, `blur` bool, `blur_size` 1-12, `inactive_opacity` 50-100, `active_opacity` 50-100, `dim` 0-50, `border_color` `#hex` or empty, `shadow` bool, `animations` bool, `anim_speed` fast/normal/relaxed. Written to `sakura-look.conf` and applied live with `hyprctl` (border color triggers `hyprctl reload`).

Related: [Architecture](architecture.md), [Appearance and styles](appearance.md), [Desktop widgets](widgets.md)
