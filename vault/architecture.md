---
title: Architecture
date: 2026-12-13
tags: [sakura, architecture]
---

# Architecture

## The big idea

Everything is controlled from the settings app. The app never edits Nix: it calls the `sakura` CLI, which writes JSON or small config files. Nix reads the JSON on rebuild.

```
Settings app (QML)  ->  sakura CLI  ->  sakura.json        -> rebuild -> NixOS
                                    ->  ~/.config/hypr/*   -> live (hyprctl / file watchers)
```

## Repo layout

| Path | What it is |
|---|---|
| `flake.nix` | Reads `user` and `host` from `sakura.json`; builds `nixosConfigurations.<host>` and passes `user`/`host` as specialArgs. |
| `configuration.nix` | System config. Timezone from `sakura.json`, Plymouth boot frames, libvirt key fix, `allowUnfree`. |
| `home.nix` | home-manager for the user. |
| `sakura.json` | The settings file the app edits. Apps, coins, user, host, timezone, plus runtime keys. |
| `modules/sakura.nix` | Turns `sakura.json` into NixOS options (apps from nixpkgs names, locale, input methods, packages the CLI needs). Builds the `sakura` and `sakura-net` commands. |
| `modules/sakura-cli.sh` | The `sakura` command (see [Sakura CLI](sakura-cli.md)). `@SAKURA_NET@` and `@XKB_RULES@` are replaced at build time. |
| `modules/sakura-net.sh` | Root helper run through `pkexec` + polkit. Only a fixed list of jobs: VPN, DNS, Tor, lid action, etc. |
| `config/sessions/hyprland/config/` | Hyprland `.conf` files, copied to `~/.config/hypr/config/` with rsync on every rebuild (`monitors.conf` excluded). |
| `config/sessions/hyprland/scripts/` | Symlinked to `~/.config/hypr/scripts` (out-of-store, so edits show without a rebuild). Holds all Quickshell QML. |
| `config/styles/*.json` | Built-in styles (Sakura, Midnight, Minimal, Neon, Wallpaper). |
| `config/cursors/sakura/` | Bibata-based cursor SVGs the CLI recolors and builds. |
| `config/programs/` | kitty, neovim, matugen templates, plymouth, rofi, zsh, etc. |

## Two kinds of settings

- **Rebuild settings** go in `sakura.json` and only take effect after Apply (a NixOS rebuild): apps, locale, input methods, timezone.
- **Runtime settings** apply instantly. `RUNTIME_KEYS` in the CLI lists the `sakura.json` keys that don't count as "changes not applied yet" (`coins`, `ui`, `markets`, `version`, `shortcuts`, `input`, `startup`, `display`). Live UI state also lives in `~/.config/hypr/settings.json` (bar, dock, widgets, intro, uiScale), which the QML watches with `inotifywait`.

Hyprland sources the small files the CLI writes: `~/.config/hypr/sakura-look.conf`, `sakura-cursor.conf`, `sakura-input.conf`, `sakura-keys.conf`, and `colors*.conf` (from matugen).

## Quickshell processes

`scripts/intro.sh` (run from `autostart.conf`) plays the Sakura intro, then starts these separate Quickshell processes:

- `Main` (popups, notifications)
- `TopBar`
- `Floating`
- `Dock`
- `Widgets` (also draws all right-click menus)

`qs_manager.sh` is the watchdog that restarts Dock and Widgets if they die, and opens or closes popups (`qs_manager.sh toggle <name>`).

**Warm-up:** Quickshell loads QML through its own `qsintercept:` URLs, so Qt's compile cache never applies and the first open of a popup compiles its whole file (Settings: ~3.4 s on the server, more on the laptop). `Main.qml` compiles the most-used popups in the background 15 s after login (`warmUp` timer, asynchronous, the main thread never blocks for more than a few ms), so the first open takes ~90 ms. Add new big popups to its `files` list.

Colors come from matugen (`MatugenColors.qml`), generated from the wallpaper or from a chosen accent color.

## Rebuild results

`sakura rebuild` logs to `$XDG_RUNTIME_DIR/sakura/rebuild.log`. Exit code 100 means the system switched but a service failed to start. The app shows that as "Applied, but X didn't start", not as a failure.

Related: [Sakura CLI](sakura-cli.md), [Settings app](settings-app.md), [Security and secrets](security.md)
