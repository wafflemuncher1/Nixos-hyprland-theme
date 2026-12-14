---
title: Windows and the dock
date: 2026-12-14
tags: [sakura, windows, dock, keybinds]
aliases: [minimize, window style, dock]
---

# Windows and the dock

## Window style (Settings > Appearance > Windows)

- **Tiling** (default): Hyprland arranges windows. `sakura-windows.conf` is just a comment.
- **Free (like Windows):** `sakura-windows.conf` adds `windowrule = float on, match:class .*`, `resize_on_border`, a 12px grab area and `general:snap`. Switching also floats or tiles the windows already open (skips `sakura-terminal` and `app-launcher`).

Hyprland picks the file up through `source = ~/.config/hypr/sakura-*.conf`.

## Minimize

There is no real minimize in Hyprland, so Sakura moves the window to the hidden workspace `special:minimized` (nothing ever shows it). Super + H, the window menu, or clicking a focused dock icon does it. `sakura window restore <address>` moves it back to the current workspace and focuses it.

## Mouse shortcuts (keybindings.conf)

`binds:drag_threshold = 8` lets one button do two things:

| Shortcut | Drag | Click |
|---|---|---|
| Super + left | move window (`bindm`) | double-click = maximize (`bindc` -> `sakura window click`, 450 ms) |
| Super + right | resize window (`bindm`) | window menu (`bindc` -> `sakura window menu`) |

In the shortcuts list, `bindc` entries get ids ending in `+CLICK` so they don't clash with the drag ones.

## Dock (`Dock.qml`)

- Click: open, jump to, or minimize the app if it's already in front (several windows: cycle). All minimized: restore the last one.
- Minimized windows show as hollow dots.
- Right-click: menu drawn by `Widgets.qml` (its windows, new window, minimize/restore all, pin, remove, close).
- Hover mode: touching the 3px edge strip pops it out (unless a fullscreen app is in front); a fixed area where the dock sits keeps it out; a 1.2 s grace period gives you time to reach it; it hides 0.7 s after the mouse leaves.
- **Hover is detected by one `HoverHandler` on `stage`, the parent of everything.** A handler on a sibling *under* the icons loses hover as soon as the mouse is over an icon (the icon's `MouseArea` takes it), which made the dock vanish before you could click. Tested: sibling = false over an icon, parent = true. Don't move it back.

Related: [Desktop widgets](widgets.md), [Appearance and styles](appearance.md), [Troubleshooting](troubleshooting.md)
