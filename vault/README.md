---
title: Sakura vault
date: 2026-12-13
tags: [sakura, index]
aliases: [Start here, Home]
---

# Sakura vault

The project brain for **Sakura**, Zane's NixOS + Hyprland OS. Claude reads this before working on the repo so it doesn't have to rediscover how everything fits together every session. Open this folder in Obsidian ("Open folder as vault", pick `~/nixos/vault`) to browse it as a graph.

Keep notes short and true. When something changes, fix the note in the same commit.

## Notes

- [Workflow](workflow.md): branches, the install command, how Zane wants work delivered. Read first, every time.
- [Architecture](architecture.md): how the flake, `sakura.json`, the `sakura` CLI, Hyprland and Quickshell fit together.
- [Sakura CLI](sakura-cli.md): every `sakura` command and which ones need a rebuild.
- [Settings app](settings-app.md): the pages of `SakuraSettings.qml`, its building blocks and the command queue.
- [Appearance and styles](appearance.md): look keys, theme, styles, cursor, bar opacity, widget colors.
- [Desktop widgets](widgets.md): the widget layer, edit mode, data sources, right-click menus.
- [Windows and the dock](windows.md): tiling vs free windows, minimize, mouse shortcuts, how the dock shows and hides.
- [Task Manager and quick menu](task-manager.md): the Task Manager app and the gear's right-click menu.
- [Performance](performance.md): how to measure (`sakura debug speed`) and the rules that keep Sakura smooth.
- [Security and secrets](security.md): where keys live and what must never be committed.
- [Testing](testing.md): how to check a change before pushing (lint, shellcheck, nix eval, renders).
- [Troubleshooting](troubleshooting.md): bugs we already hit and how they were fixed.
- [Roadmap](roadmap.md): what's done, what's parked, ideas.

## Folders

- [daily](daily/INDEX.md): Zane's own scratch notes and session logs (anything goes).
