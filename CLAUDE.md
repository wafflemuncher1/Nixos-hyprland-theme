# Sakura: notes for Claude

This repo is **Sakura**, Zane's NixOS + Hyprland OS (flake at `~/nixos`, host `waffle`, user `waffle`). The project knowledge lives in the Obsidian vault at [vault/README.md](vault/README.md). Read it before changing anything, and read the vault note for the area you're working in.

## Rules that always apply

- Push finished work to the `sakura` branch only. Never push to `main`; Zane merges himself.
- Never commit keys, tokens, VPN configs or passwords. The repo is public. Secrets go in `/etc/sakura/secrets`.
- Everything must be controllable from the settings app. Nobody should have to edit files by hand.
- New features go through the `sakura` CLI (`modules/sakura-cli.sh`); the QML only calls it.
- Hyprland stays on 0.54.x (hyprlang). Don't suggest upgrading.
- Keep it light: the laptop is a Ryzen 3 3250U with 6 GB RAM.
- Before pushing: shellcheck, qmllint, and a `nix eval` of `nixosConfigurations.waffle` (see [vault/testing.md](vault/testing.md)).
- Give Zane complete copy-paste files and commands, never diffs, and the install command from [vault/workflow.md](vault/workflow.md).
- When you change how something works, update its vault note in the same commit. Check `vault/daily/` for Zane's newest notes at the start of a session.
