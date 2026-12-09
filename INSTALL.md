<p align="center"><img src="config/sessions/hyprland/scripts/quickshell/sakura/assets/sakura-wordmark.png" alt="Sakura" width="300"></p>

# Installing Sakura

This takes about 30–60 minutes, most of it waiting for downloads. You'll install plain NixOS first, then switch it over to Sakura.

> **Beta:** Sakura has mostly been run on one laptop so far (ASUS Vivobook, AMD). If you hit a problem, [open an issue](https://github.com/wafflemuncher1/Nixos-hyprland-theme/issues) with what you did and the output of `sakura log`.

---

## Before you start

| You need | Why |
|---|---|
| A **UEFI** computer (almost anything from the last 10 years) | Sakura uses the systemd-boot boot menu |
| **40 GB+** free disk space | NixOS keeps old versions so you can roll back |
| **AMD or Intel** graphics | NVIDIA works with extra setup, see [NVIDIA](#nvidia) |
| An internet connection | Everything downloads during install |
| A USB stick (4 GB+) | To install NixOS |

**Back up anything you care about.** Installing NixOS on a whole disk erases it.

**Trying it out first?** Sakura runs in a virtual machine too (GNOME Boxes or virt-manager, 4 GB RAM, 3D acceleration on). Animations will be slower there.

---

## Step 1 · Install NixOS

1. Download the **graphical installer ISO** from [nixos.org/download](https://nixos.org/download/#nixos-iso).
2. Write it to a USB stick with [Ventoy](https://www.ventoy.net), [balenaEtcher](https://etcher.balena.io) or `dd`.
3. Boot from the USB stick and run the installer:
   - **Pick any desktop** (or "No desktop"). Sakura replaces it.
   - **Remember the username you create.** You'll need it in step 3.
4. Reboot into your new NixOS and log in.

---

## Step 2 · Get Sakura

Open a terminal and run:

```bash
# git isn't installed yet, so borrow it for this terminal
nix-shell -p git

# download Sakura to ~/nixos
git clone https://github.com/wafflemuncher1/Nixos-hyprland-theme ~/nixos
cd ~/nixos

# use YOUR computer's disk setup, not mine
cp /etc/nixos/hardware-configuration.nix ~/nixos/hardware-configuration.nix
```

> **Want to back up your setup to GitHub later?** [Fork the repo](https://github.com/wafflemuncher1/Nixos-hyprland-theme/fork) first and clone your fork instead. Settings → System → *Back up to GitHub* pushes to whatever repo you cloned.

---

## Step 3 · Make it yours

Open `~/nixos/sakura.json` in any editor (`nano ~/nixos/sakura.json`) and change these lines:

```jsonc
{
  "version": 1,
  "host": "my-laptop",              // your computer's name (letters, numbers, dashes)
  "user": "alex",                   // EXACTLY the username from step 1
  "timezone": "America/New_York",   // yours: https://en.wikipedia.org/wiki/List_of_tz_database_time_zones
  "apps": [ "kitty", "google-chrome" ],   // apps to install (add more later in the App Library)
  "coins": [ "bitcoin", "ethereum" ]      // crypto in the bar, or [] for none
}
```

> **The `user` must match your login name.** If it doesn't, you'll get a new empty user with no password. To check yours, run `whoami`.

Then save your changes into git (the system only sees files git knows about):

```bash
cd ~/nixos
git add -A
git -c user.name="$(whoami)" -c user.email="$(whoami)@localhost" commit -m "My computer"
```

---

## Step 4 · Point NixOS at Sakura

Sakura lives in `~/nixos`. This makes `/etc/nixos` point there too, and keeps your old config as a backup:

```bash
sudo mv /etc/nixos /etc/nixos.before-sakura
sudo ln -s ~/nixos /etc/nixos
```

---

## Step 5 · Build it

Swap `my-laptop` for the `host` you put in `sakura.json`:

```bash
sudo nixos-rebuild switch --flake ~/nixos#my-laptop \
  --option extra-experimental-features "nix-command flakes"
```

This downloads several GB and can take 20–40 minutes the first time. Warnings are fine; it's done when you get your prompt back without a red `error:`.

**If it fails,** scroll up to the first `error:` line and see [Troubleshooting](#troubleshooting). Your system won't have changed.

---

## Step 6 · Reboot into Sakura

```bash
reboot
```

1. You'll see the Sakura boot screen, then the login screen.
2. Make sure the session (gear icon, bottom-right) is **Hyprland**, then log in.
3. The Sakura intro plays, your desktop fades in, and the **setup wizard** opens: your name (the only required step), time zone and keyboard, look, apps and privacy. Skip anything you like. You can rerun it anytime from Settings → About Sakura, or with `sakura setup`.

### First things to try

| | |
|---|---|
| **Super + Shift + S** | Settings |
| **Super + D** | Sakura Search (apps, files, settings, math) |
| **Super + Enter** | Terminal |
| **Super + W** | Pick a wallpaper (colors follow it) |
| **Super + T** | Notifications, battery, sound |
| Move the mouse to the bottom edge | The dock |

From now on, **don't edit Nix files to change things.** Use settings, then click **Apply**. In a terminal, `update` or `sakura rebuild` applies changes, and `sakura update` updates everything.

---

## Updating Sakura

Get the newest Sakura from GitHub, then apply:

```bash
cd ~/nixos
git pull
sakura rebuild
```

If `git pull` says there's a **conflict in `sakura.json` or `hardware-configuration.nix`**, keep yours:

```bash
git checkout --ours sakura.json hardware-configuration.nix
git add -A && git commit --no-edit
```

---

## Troubleshooting

**`error: ... users.users.<name> ...` or I can't log in after reboot.** The `user` in `sakura.json` doesn't match your login. Reboot, pick the **previous entry** in the boot menu, fix `sakura.json`, and rebuild.

**`error: ... hardware-configuration.nix ...` or `fileSystems` / boot errors.** You're still using my hardware file. Repeat the `cp /etc/nixos.before-sakura/hardware-configuration.nix ~/nixos/` step, then `git add -A` and rebuild.

**`error: path ... is not tracked by Git`** or a file seems ignored. Run `git add -A` in `~/nixos` and rebuild.

**`experimental feature 'flakes' is disabled`.** Add the `--option extra-experimental-features "nix-command flakes"` part from step 5. After the first build, Sakura turns flakes on for you.

**The login screen opens GNOME instead of Sakura.** Pick **Hyprland** from the gear icon at the login screen. It'll remember it.

**Black screen after login.** Press **Super + Enter** for a terminal and run `~/.config/hypr/scripts/qs_manager.sh close` to restart the bar and dock. If that doesn't help, reboot and choose the previous boot entry, then report it.

**Apply says "Applied, but X didn't start."** Your changes worked; one service didn't. `sakura log` shows which. Report it if it keeps happening.

**Something else broke.** Settings → System → *Roll back to the previous version*, or pick an older entry in the boot menu. Then [open an issue](https://github.com/wafflemuncher1/Nixos-hyprland-theme/issues) with the output of `sakura log 80`.

### NVIDIA

NVIDIA isn't set up by default. Before step 5, add this to `configuration.nix` (inside the big `{ … }`):

```nix
services.xserver.videoDrivers = [ "nvidia" ];
hardware.nvidia = {
  modesetting.enable = true;
  open = true;          # RTX 20-series and newer; use false for older cards
};
```

Please report how it goes, since Sakura hasn't been tested on NVIDIA yet.

### Intel graphics: boot screen shows late

Change `boot.initrd.kernelModules = [ "amdgpu" ];` in `configuration.nix` to `[ "i915" ]` (or `[ "xe" ]` on the newest Intel chips) so the boot animation can show earlier.

---

## Uninstalling

Your old config is still in `/etc/nixos.before-sakura`:

```bash
sudo rm /etc/nixos
sudo mv /etc/nixos.before-sakura /etc/nixos
sudo nixos-rebuild switch
```

Or pick an older, pre-Sakura entry in the boot menu.
