<p align="center"><img src="config/sessions/hyprland/scripts/quickshell/sakura/assets/sakura-wordmark.png" alt="Sakura" width="420"></p>

<p align="center">
  <b>A NixOS + Hyprland desktop you control from one settings app.</b><br>
  No editing Nix files by hand. Change it, click Apply, done. Break something? Roll back in one click.
</p>

<p align="center">
  <img alt="NixOS unstable" src="https://img.shields.io/badge/NixOS-unstable-5277C3?logo=nixos&logoColor=white">
  <img alt="Hyprland" src="https://img.shields.io/badge/Hyprland-0.54-58E1FF">
  <img alt="Quickshell" src="https://img.shields.io/badge/shell-Quickshell-f5c2e7">
  <img alt="License AGPL-3.0" src="https://img.shields.io/badge/license-AGPL--3.0-blue">
  <img alt="Status beta" src="https://img.shields.io/badge/status-beta%20·%20testers%20welcome-ff8fb1">
</p>

<p align="center">
  <a href="INSTALL.md"><b>Install guide</b></a> ·
  <a href="#features">Features</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#the-sakura-command">The sakura command</a> ·
  <a href="#faq--troubleshooting">FAQ</a> ·
  <a href="https://github.com/wafflemuncher1/Nixos-hyprland-theme/issues">Report a problem</a>
</p>

<p align="center"><img src="previews/home.png" alt="Sakura settings, Home page" width="900"></p>

---

## What is Sakura?

Sakura turns NixOS into a desktop that feels like one finished OS instead of a pile of config files. Under the hood it's still plain NixOS with Hyprland, so you keep everything NixOS is great at: every change is a new **version** of your system, and if one breaks you pick the previous one (from settings or the boot menu) and you're back.

What Sakura adds on top:

- **One settings app** (Super + Shift + S) for apps, looks, the bar and dock, keyboard, displays, power, network and privacy, VPN keys, updates and backups.
- **One command**, `sakura`, which the settings app uses too. Anything you can click, you can script.
- **One settings file**, `sakura.json`, as the source of truth. The settings app writes it for you.
- **Its own look:** a blossom boot animation and login intro, a custom bar and dock, Sakura Search, a notification center, and colors that follow your wallpaper.

> **Status: beta.** Sakura is my daily driver and is ready for people who are comfortable with a fresh NixOS install. Read the [install guide](INSTALL.md), and please [report anything that breaks](https://github.com/wafflemuncher1/Nixos-hyprland-theme/issues).

---

## Screenshots

| | |
|:---:|:---:|
| <img src="previews/intro.png" alt="Sakura intro animation"><br>**Login intro.** The branch grows, blossoms open, then your desktop fades in. | <img src="previews/bar-and-dock.png" alt="Bar and Dock settings"><br>**Bar & Dock.** Pick colors with a color picker, move the bar to the top or bottom, set up the dock. |
| <img src="previews/app-library.png" alt="App Library"><br>**App Library.** Hand-picked apps by category, plus search across 120,000+ packages. | <img src="previews/my-apps.png" alt="My Apps"><br>**My Apps.** Everything installed, with Open and Uninstall. |
| <img src="previews/search.png" alt="Sakura Search"><br>**Sakura Search** (Super + D). Apps, files, settings and the web. | <img src="previews/calculator.png" alt="Calculator in search"><br>**Answers and a calculator** right in search: math, unit conversion, time zones, crypto prices. |
| <img src="previews/notification-center.png" alt="Notification center"><br>**Notification center.** Grouped by app, per-app mute, Do Not Disturb, battery, sound and power modes. | <img src="previews/dock.png" alt="Dock"><br>**Dock.** Your most-used and pinned apps, dots for open windows, slides in on hover. |
| <img src="previews/network-privacy.png" alt="Network and Privacy"><br>**Network & Privacy.** VPN with kill switch, private DNS, MAC randomizing, Tor, Tailscale. | <img src="previews/system.png" alt="System page"><br>**System.** Apply with a live log, update, free up space, roll back, back up to GitHub. |
| <img src="previews/appearance.png" alt="Appearance"><br>**Appearance.** Wallpaper colors or your own, gaps, borders, blur, rounding, animations. | <img src="previews/about.png" alt="About Sakura"><br>**About Sakura.** Version, credits and license. |
| <img src="previews/calendar-weather.png" alt="Calendar and weather"><br>Calendar and weather | <img src="previews/wallpaper-picker.png" alt="Wallpaper picker"><br>Wallpaper picker (Super + W) |
| <img src="previews/music.png" alt="Music player"><br>Music player with equalizer (Super + Q) | <img src="previews/lock-screen.png" alt="Lock screen"><br>Lock screen (Super + L) |
| <img src="previews/wifi.png" alt="Wi-Fi"><br>Wi-Fi (Super + U) | <img src="previews/bluetooth.png" alt="Bluetooth"><br>Bluetooth |
| <img src="previews/monitors.png" alt="Monitors"><br>Monitors (Super + P) | <img src="previews/focus-time.png" alt="Focus time"><br>Screen time / focus tracker (Super + Shift + T) |

---

## Features

### Settings app
Open it with **Super + Shift + S**, from the bar, or by searching for any setting in Sakura Search.

| Page | What you can do |
|---|---|
| **Home** | Your hardware at a glance, live CPU / RAM / temperature / storage, battery health, one-click "copy my specs". |
| **Profile** | Your name, picture and greeting. |
| **Appearance** | Six simple tabs. **Styles**: one-click looks (Sakura, Midnight, Minimal, Neon, Wallpaper) that change colors, bar, dock, widgets, windows and cursor together; save your own and they show up right there to click back to; share and import them as files. **Colors**: color pickers for your main color, the bar, desktop widgets and the window border. **Windows**: gaps, borders, rounding, dim other windows, interface size. **See-through**: bar opacity, widget backgrounds, window opacity, blur. **Cursor**: Sakura's cursor in any two colors, any installed theme, or import one. **Motion**: animations, speed, the login intro. |
| **Bar & Dock** | Bar main and accent colors (color picker), opacity, top or bottom. What shows in the bar, clock style, workspaces, crypto ticker. Dock on/off, hover or always, left/bottom/right, open-app dots, how many apps. |
| **Keyboard & Input** | Keyboard layouts and switching, key repeat, touchpad, mouse speed, apps that start at login. |
| **Display & Power** | Resolution, refresh rate and scale (with a 15-second "keep or revert"), brightness, night light, power mode, battery charge limit, screen timeout, what closing the lid does, **Gaming Mode**. |
| **Phone Link** | Pair your phone (KDE Connect): notifications, battery, sending files, clipboard. |
| **App Library** | Hand-picked apps in 10 categories, plus search all of nixpkgs. Click Get, then Apply. |
| **My Apps** | Every installed app, with Open, and Uninstall for the ones you added. |
| **Markets** | Your crypto watchlist for the bar and the markets popup. |
| **Network & Privacy** | VPN on/off with kill switch, private DNS (Cloudflare, Quad9, Mullvad, ad-blocking, NextDNS), random Wi-Fi MAC address, Tor, Tailscale. |
| **Keys & VPN** | Import WireGuard files (Proton, Mullvad, anything). Stored root-only in `/etc/sakura/secrets`, never in this repo. |
| **System** | Apply changes with a live log, test-build first, update everything, free up space, roll back, back up your config to GitHub. |
| **About Sakura** | Version, credits, license. |

### Desktop
- **Desktop widgets (Super + Shift + W):** glass cards on your wallpaper: clock (digital, analog or words), now playing, synced lyrics (from lrclib.net), weather (Open-Meteo, you type your city), calendar, system stats, and notes & to-do. Drag to move, S/M/L to resize, gear for options.
- **Bar:** workspaces, music, clock, crypto ticker, VPN button, Wi-Fi, volume, battery. Custom colors, top or bottom.
- **Dock:** pinned plus most-used apps, running-app dots, click to open or jump to a window, right-click to pin, unpin or close, and a button that opens Sakura Search.
- **Sakura Search (Super + D):** apps (most recent first), files, every settings page, a calculator panel (Tab), unit and time-zone answers, coin prices, web search.
- **Notification center (Super + T):** grouped notifications, per-app mute, Do Not Disturb for 1 hour or until turned off, battery ring, power modes, volume, brightness and mic, output device picker, Gaming Mode and Night light toggles.
- **Gaming Mode (Super + G):** switches to the performance power profile, turns off animations, blur and shadows, allows screen tearing for lower latency, and silences notifications. Turning it off puts everything back.
- **Boot and login:** a blossom boot screen, then the Sakura intro the moment Hyprland starts.
- **Safety net:** every Apply is a new system version. Roll back from settings, or choose an older version in the boot menu.

### Keyboard shortcuts (defaults, changeable in Keys)

| Keys | Action | Keys | Action |
|---|---|---|---|
| Super + D | Sakura Search | Super + Shift + S | Settings |
| Super + Enter | Terminal (kitty) | Super + X | Close window |
| Super + E | Files | Super + F | Firefox |
| Super + T | Notification center | Super + G | Gaming Mode |
| Super + W | Wallpaper picker | Super + L | Lock |
| Super + Q | Music | Super + I | Volume |
| Super + U | Network | Super + P | Monitors |
| Super + Y | Markets | Super + O | Clipboard history |
| Super + 1–9 | Switch workspace | Super + arrows | Move focus |
| Print | Screenshot area | Super + Print | Screenshot screen |

---

## Install

Full step-by-step guide: **[INSTALL.md](INSTALL.md)**.

In short: install plain NixOS, clone this repo to `~/nixos`, copy in your own `hardware-configuration.nix`, put your username and computer name in `sakura.json`, and rebuild.

**Requirements:** a UEFI computer, about 40 GB of free disk space, an internet connection. AMD and Intel graphics work out of the box; NVIDIA needs extra setup (see the FAQ).

---

## The `sakura` command

Everything the settings app does goes through `sakura`, so you can also do it from a terminal:

```bash
sakura status                 # what's going on: version, pending changes, rebuild state
sakura apps add obs-studio    # add an app (then apply)
sakura apps remove discord    # remove an app you added
sakura rebuild                # apply your changes
sakura rebuild test           # try them without making a boot entry
sakura update                 # update everything (undoes itself if the build fails)
sakura rollback               # go back to the previous system
sakura clean                  # free up space (keeps the last 2 weeks of versions)
sakura game toggle            # Gaming Mode on/off
sakura ui set bar.position bottom
sakura dock pin com.google.Chrome
sakura log                    # the last rebuild's log
sakura help                   # everything else
```

---

## How it's put together

```
~/nixos  (also /etc/nixos)
├── sakura.json              ← your settings: user, host, timezone, apps, coins…
├── flake.nix                ← reads user/host from sakura.json
├── configuration.nix        ← the system (boot, login, services)
├── home.nix                 ← your user (home-manager)
├── hardware-configuration.nix  ← YOUR computer's disks (made by the NixOS installer)
├── modules/
│   ├── sakura.nix           ← turns sakura.json into NixOS options
│   ├── sakura-cli.sh        ← the `sakura` command
│   └── sakura-net.sh        ← small root helper for VPN / DNS / Tor (runs via polkit)
└── config/sessions/hyprland/
    ├── config/              ← Hyprland config
    └── scripts/quickshell/  ← bar, dock, search, settings app, popups (QML)
```

- **Needs a rebuild:** anything that changes the system (apps, services, network privacy, boot). It lives in `sakura.json`, and the settings app shows "N changes not applied yet" until you Apply.
- **Changes live, no rebuild:** looks, bar, dock, keyboard, displays and shortcuts. These live in `~/.config/hypr/` and apply instantly.
- **Secrets:** VPN keys and similar live in `/etc/sakura/secrets` (root only). Nothing secret is ever committed or pushed.

---

## FAQ & troubleshooting

**Something broke after Apply.** Open settings → System → *Roll back to the previous version*. If you can't log in, reboot and pick an older entry in the boot menu.

**Apply says "Applied, but X didn't start".** Your changes went through; one background service failed. Check `sakura log`, and report it if it keeps happening.

**The intro or boot animation doesn't show.** You can turn the intro off or on in Appearance → Motion. The boot screen depends on your graphics driver loading early (AMD is set up; on Intel you can add `i915` next to `amdgpu` in `boot.initrd.kernelModules`).

**I have an NVIDIA GPU.** It's not set up yet. You'll need to add the usual NixOS NVIDIA options (`hardware.nvidia`, `services.xserver.videoDrivers = [ "nvidia" ]`) to `configuration.nix`. Testers with NVIDIA, please report how it goes.

**Where's my stuff on GitHub?** System → *Back up to GitHub* pushes your config to your own fork. Your keys never go with it.

**Can I edit the Nix files myself?** Yes. It's normal NixOS. Sakura only owns `sakura.json` and the `sakura-*.conf` files in `~/.config/hypr/`.

---

## Roadmap

- [ ] Sakura login screen to match the intro
- [x] Style presets (one-click looks), import and share them, custom cursors
- [x] Desktop widgets: clock, now playing, synced lyrics, weather, calendar, system stats, notes & to-do (Super + Shift + W to edit)
- [x] First-login setup wizard (name, region, look, apps, privacy; everything but your name is optional)
- [ ] Installer ISO
- [ ] Optional AI screen helper

---

## Credits & license

Sakura is made by [wafflemuncher1](https://github.com/wafflemuncher1). It started as a fork of [Illia Miroshnichenko](https://github.com/ilyamiro)'s NixOS configuration and has since been heavily rebuilt.

The Sakura cursor's shapes are from [Bibata Modern](https://github.com/ful1e5/Bibata_Cursor) (GPL-3.0), recolored on your computer. Built with [NixOS](https://nixos.org), [Hyprland](https://hyprland.org), [Quickshell](https://quickshell.org) and [Matugen](https://github.com/InioX/matugen). App icons in the App Library are from [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) (GPL-3.0).

Copyright (C) 2026 Illia Miroshnichenko
Copyright (C) 2026 wafflemuncher1

Sakura is free software under the **GNU Affero General Public License v3.0 or later**. See [LICENSE.md](LICENSE.md).
