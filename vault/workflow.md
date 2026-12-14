---
title: Workflow
date: 2026-12-13
tags: [sakura, workflow, rules]
---

# Workflow

## Branches

- `main` is Zane's laptop config. Claude never pushes to `main`.
- `sakura` is where Claude pushes finished work. Zane merges it himself.
- Backup tag: `pre-cherry-settings` (the state before the settings rewrite). Keep it.
- Zane's own `sakura.json` changes live on `main` (his apps, coins, user/host). Don't overwrite them from `sakura`.

## Install command (Zane runs this on the laptop)

```
cd ~/nixos && git add -A && git commit -m "My settings"; git fetch origin && git merge origin/sakura && update && pkill quickshell; ~/.config/hypr/scripts/qs_manager.sh close; git push
```

`update` is his alias for the NixOS rebuild. `~/nixos` is the flake (also reachable as `/etc/nixos`).

When a change only touches QML or the CLI, the same command still works; the rebuild just finishes quickly.

## How Zane wants work delivered

- Complete, copy-paste-ready files and commands. Never diffs.
- No extra files nobody asked for.
- As little manual work as possible: if it can be a settings toggle, make it one. Nobody should have to edit files by hand.
- Direct, informal tone.
- Files Claude sends land in `~/Downloads`. Any command that uses a downloaded file must grab the newest copy (the browser renames duplicates) and check it's the right one.
- Test before pushing (see [Testing](testing.md)), then give the install command and what to try.

## Hardware it has to run well on

ASUS Vivobook, Ryzen 3 3250U, AMD iGPU, 6 GB RAM. Keep things light: no heavy background services, no huge images, prefer one shared process over many.

Hyprland is pinned to **0.54.x** on purpose. Zane hates Lua configs and wants to stay on hyprlang, so don't suggest upgrading past it.

Related: [Architecture](architecture.md), [Security and secrets](security.md)
