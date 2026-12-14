---
title: Task Manager and quick menu
date: 2026-12-14
tags: [sakura, tasks, menus]
aliases: [task manager, quick menu, start menu, power menu]
---

# Task Manager and quick menu

## Task Manager (`quickshell/tasks/TaskManager.qml`)

A Main.qml popup (`tasks` in `WindowRegistry.js`), opened with Ctrl+Shift+Esc, `sakura tasks open`, the quick menu or search. Three tabs:

- **Processes:** Apps (anything with a Hyprland window, plus all its child processes), Background (yours, no window), System (other users, collapsed). Sort by name, CPU or memory; search; click a row, then End task (or Delete). Shift + click forces it.
- **Performance:** CPU, memory, disk, network and GPU (`gpu_busy_percent`, AMD) with 2-minute graphs.
- **Startup:** the `sakura startup` list with Remove, plus a button to the "Open at login" card (Keyboard & Input page).

Data: `sakura tasks list`, polled every 2 s. One `awk` pass over `/proc/[0-9]*/stat`; CPU is measured against the previous reading kept in `$RUN_DIR/tasks.prev`, so it means "since the last refresh", like Windows. Kernel threads are skipped.

End task refuses: `TASKS_PROTECTED` (Hyprland, Xwayland, systemd, dbus, pipewire, wireplumber, login managers, sakura-net), and other users' processes (no admin escalation).

Never name a QML property `data` (or `children`, `resources`, `states`): every Item already has them. A `property var data` made the window hang on load.

## Quick menu (right-click the gear in the top bar)

`sakura menu start` builds it and shows it at the mouse through the `Widgets.qml` menu host (see [Desktop widgets](widgets.md)). Like right-clicking Start on Windows: search, apps, App Library, Task Manager, terminal, files, settings pages, and a power row (lock, sleep, log out, restart, shut down). Row chips can be icons with a `tip`.

Related: [Windows and the dock](windows.md), [Desktop widgets](widgets.md), [Sakura CLI](sakura-cli.md)
