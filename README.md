<p align="center"><img src="config/sessions/hyprland/scripts/quickshell/sakura/assets/sakura-wordmark.png" alt="Sakura" width="420"></p>

A NixOS + Hyprland desktop you control from one settings app. No editing Nix files by hand.

- **Boot:** a blossoming-branch boot animation, and the system calls itself Sakura.
- **Apps:** search 120,000+ packages, click Add, click Apply.
- **Home:** your hardware, live CPU/RAM/temp, battery health, one-click "copy specs".
- **Keys & VPN:** import a Proton/Mullvad/any WireGuard file. Keys are stored root-only and never pushed to git.
- **System:** apply with a live log, update everything, roll back if anything breaks, back up to GitHub.
- **Bar:** VPN toggle, live crypto ticker, markets popup, 12-hour clock.
- **Look, keyboard, display, network:** colors, gaps, shortcuts, layouts, screens, night light, power, private DNS, VPN kill switch, Tor.

Everything goes through one command, `sakura`, which the settings app uses too:

```bash
sakura apps add firefox     # add an app
sakura rebuild              # apply your changes
sakura update               # update everything (undoes itself if the build fails)
sakura rollback             # go back to the previous system
sakura help                 # everything else
```

Your settings live in `sakura.json`. Your profile and keys live outside this repo, so they never end up on GitHub.

## Credits & license

Sakura started as a fork of [Illia Miroshnichenko](https://github.com/ilyamiro)'s NixOS configuration and has since been heavily modified by [wafflemuncher1](https://github.com/wafflemuncher1).

Copyright (C) 2026 Illia Miroshnichenko
Copyright (C) 2026 wafflemuncher1

Sakura is free software under the GNU Affero General Public License v3.0 or later. See [LICENSE.md](LICENSE.md).
