---
title: Testing
date: 2026-12-13
tags: [sakura, testing]
---

# Testing

Check before every push. A broken push means Zane's laptop rebuild fails.

## Every change

- **Shell:** `shellcheck -S warning modules/sakura-cli.sh modules/sakura-net.sh`
- **QML:** `qmllint` (or `pyside6-qmllint`) on the changed files. Ignore the unqualified-access and Quickshell import noise, fix real errors.
- **Nix:** evaluate the whole system without building:
  `nix eval --raw .#nixosConfigurations.waffle.config.system.build.toplevel.drvPath`
  (add `--extra-experimental-features 'nix-command flakes'` if needed). It must print a `.drv` path.
- **Quickshell imports:** no line above the last `import` may contain `{`, not even a comment. Quickshell's file scanner stops reading imports there, and the file then fails on the real laptop even though `qmllint` and offscreen renders pass. Check:
  `for f in $(find config -name '*.qml'); do awk '/^import/{exit} /\{/{print FILENAME": "FNR": "$0; exit}' "$f"; done` (must print nothing)

## CLI changes

Copy the CLI to a temp folder with a fake `HOME` and stub commands on `PATH` (`hyprctl`, `notify-send`, `curl`, etc.). Replace `@SAKURA_NET@` and `@XKB_RULES@`, then run the commands and check the JSON and conf files they write. Don't run CLI tests in a folder that holds a file named after a style id (`style_file` checks style ids first now, but be careful).

## Speed

To time a QML file, load it with `QQmlEngine` + `QQmlComponent` in Python and time compile and `create()`, with `QML_DISABLE_DISK_CACHE=1` to match Quickshell. Count items with `findChildren(QQuickItem)`. After touching Settings, render every page and grep the log for `ReferenceError` / `TypeError`: a page reaching into another page's ids only fails at runtime.

## QML changes

Render the window offscreen with a stub `Quickshell` module (fake `Process` that returns canned JSON for each `sakura ...` command) and look at the screenshot. Check every tab or mode you touched.

## Can't be tested off the laptop

Plymouth, the intro, fcitx5 typing, cursor build speed and anything that needs a real Hyprland session. Tell Zane exactly what to try after installing.

Related: [Workflow](workflow.md), [Troubleshooting](troubleshooting.md)
