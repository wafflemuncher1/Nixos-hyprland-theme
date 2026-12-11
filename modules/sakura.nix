# ╔══════════════════════════════════════════════════════════════════╗
# ║  Sakura — settings bridge                                        ║
# ║                                                                  ║
# ║  Reads ../sakura.json (written by the settings app / `sakura`    ║
# ║  command) and turns it into real NixOS config. Nobody has to     ║
# ║  edit Nix to add an app: the settings app edits the JSON, this   ║
# ║  does the rest.                                                  ║
# ║                                                                  ║
# ║  Secrets NEVER go in sakura.json. They live in                   ║
# ║  /etc/sakura/secrets (root-only, outside git).                   ║
# ╚══════════════════════════════════════════════════════════════════╝

{ config, pkgs, lib, ... }:

let
  settings = lib.importJSON ../sakura.json;
  get = path: default: lib.attrByPath path default settings;

  # "google-chrome" -> pkgs.google-chrome, "jetbrains.idea" -> pkgs.jetbrains.idea
  # Unknown names are skipped with a warning instead of breaking the rebuild.
  resolveApp = name:
    let path = lib.splitString "." name;
    in
      if lib.hasAttrByPath path pkgs
      then lib.getAttrFromPath path pkgs
      else lib.warn "sakura: app '${name}' was not found in nixpkgs, skipping it" null;

  apps = lib.filter (p: p != null) (map resolveApp (get [ "apps" ] [ ]));

  # Root helper for Network & Privacy (VPN, DNS, Tor). Only does a fixed
  # list of jobs and checks its arguments; see sakura-net.sh.
  sakuraNet = pkgs.writeShellScriptBin "sakura-net" (
    builtins.replaceStrings [ "@PATH@" ] [
      (lib.makeBinPath [
        pkgs.wireguard-tools pkgs.iproute2 pkgs.iptables pkgs.procps
        pkgs.coreutils pkgs.gnugrep pkgs.gnused pkgs.gawk pkgs.jq pkgs.bash
        config.systemd.package config.networking.resolvconf.package
      ])
    ] (builtins.readFile ./sakura-net.sh)
  );
  sakuraNetBin = "${sakuraNet}/bin/sakura-net";

  # The `sakura` command the settings app talks to
  sakuraCli = pkgs.writeShellScriptBin "sakura" (
    builtins.replaceStrings [ "@SAKURA_NET@" "@XKB_RULES@" ]
      [ sakuraNetBin "${pkgs.xkeyboard_config}/share/X11/xkb/rules/base.lst" ]
      (builtins.readFile ./sakura-cli.sh)
  );

  # ── Typing in other languages ────────────────────────────────────
  # A keyboard layout alone can't type Japanese, Chinese or Korean: those
  # need an input method (fcitx5) that turns keys into characters.
  imeAddons = {
    japanese = pkgs.fcitx5-mozc;
    chinese = pkgs.qt6Packages.fcitx5-chinese-addons;
    korean = pkgs.fcitx5-hangul;
    vietnamese = pkgs.qt6Packages.fcitx5-unikey;
  };
  imeNames = { japanese = "mozc"; chinese = "pinyin"; korean = "hangul"; vietnamese = "unikey"; };
  ime = lib.filter (l: lib.hasAttr l imeAddons) (get [ "ime" ] [ ]);
  locale = get [ "locale" ] "en_US.UTF-8";
  cjk = ime != [ ] || builtins.elem (builtins.substring 0 2 locale) [ "ja" "zh" "ko" ];

  macModes = [ "preserve" "stable" "random" ];
  mac = get [ "network" "mac" ] "preserve";
in
{
  environment.systemPackages = apps ++ [
    sakuraCli
    sakuraNet
    pkgs.jq
    pkgs.pciutils         # lspci: graphics card name on the Home page
    pkgs.wl-clipboard     # wl-copy: "Copy specs" button
    pkgs.wireguard-tools  # wg: VPN status
    pkgs.hyprsunset       # night light (Display & Power)
    pkgs.brightnessctl    # brightness slider
    pkgs.librsvg          # rsvg-convert: draws the Sakura cursor in your colors
    pkgs.xcursorgen       # packs it into a cursor theme
    pkgs.unzip            # importing cursor themes from .zip
    pkgs.curl             # weather and lyrics for the desktop widgets
  ];

  # ── Language ───────────────────────────────────────────────────────
  # Menus and apps in your language (Settings → Keyboard & Input).
  i18n.defaultLocale = lib.mkOverride 90 locale;
  i18n.extraLocaleSettings = lib.mkOverride 90 (lib.genAttrs [
    "LC_ADDRESS" "LC_IDENTIFICATION" "LC_MEASUREMENT" "LC_MONETARY" "LC_NAME"
    "LC_NUMERIC" "LC_PAPER" "LC_TELEPHONE" "LC_TIME"
  ] (_: locale));

  # Japanese / Chinese / Korean / Vietnamese typing. Switch between your
  # keyboard and these with Ctrl + Space.
  i18n.inputMethod = lib.mkIf (ime != [ ]) {
    enable = true;
    type = "fcitx5";
    fcitx5.waylandFrontend = true;
    fcitx5.addons = map (l: imeAddons.${l}) ime ++ [ pkgs.fcitx5-gtk ];
    fcitx5.settings.inputMethod = {
      GroupOrder."0" = "Default";
      "Groups/0" = { Name = "Default"; "Default Layout" = "us"; DefaultIM = imeNames.${builtins.head ime}; };
      "Groups/0/Items/0".Name = "keyboard-us";
    } // lib.listToAttrs (lib.imap1 (i: l: lib.nameValuePair "Groups/0/Items/${toString i}" { Name = imeNames.${l}; }) ime);
  };
  # Fonts so those languages show up instead of boxes
  fonts.packages = lib.mkIf cjk [ pkgs.noto-fonts-cjk-sans ];

  # ── Phone Link ─────────────────────────────────────────────────────
  # KDE Connect: phone notifications, shared clipboard, send files, find my
  # phone. Off until you turn it on (it opens ports 1714-1764 on your network).
  programs.kdeconnect.enable = get [ "phone" "enable" ] false;

  # ── Display & Power ────────────────────────────────────────────────
  # What closing the lid does is set live by `sakura power lid` (sakura-net
  # writes a logind drop-in in /run and reloads logind), and again at boot.

  # The system calls itself Sakura (boot menu, os-release, fetch tools).
  # Under the hood it's still NixOS, so `nixos-rebuild` and friends work as usual.
  system.nixos.distroName = "Sakura";

  # A copy of the settings this system was built from, so the settings app
  # can tell you when you have changes that still need a rebuild.
  environment.etc."sakura/applied.json".text = builtins.readFile ../sakura.json;

  # Secrets folder: you (wheel) can see WHICH keys exist, but every file
  # inside is root-only, so nobody can read the values without sudo.
  systemd.tmpfiles.rules = [
    "d /etc/sakura/secrets 0750 root wheel -"
  ];

  # ── Network & Privacy ──────────────────────────────────────────────
  # Tor and Tailscale are always installed so the switches in settings
  # can turn them on and off instantly; sakura-net stops the ones you
  # switched off at every boot.
  services.tor = {
    enable = lib.mkDefault true;
    client.enable = lib.mkDefault true;
  };
  services.tailscale.enable = lib.mkDefault true;
  services.resolved.enable = true;

  # Wi-Fi MAC address: your real one, a fake one per network, or a new
  # fake one every time you connect.
  networking.networkmanager.wifi.macAddress =
    if builtins.elem mac macModes then mac
    else lib.warn "sakura: network.mac must be one of ${toString macModes}" "preserve";

  # Lets you (wheel) run the network helper without typing a password,
  # so the VPN button and settings switches just work.
  security.polkit.enable = true;
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.policykit.exec" &&
          action.lookup("program") == "${sakuraNetBin}" &&
          subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';

  # At startup: encrypted DNS, Tor/Tailscale on or off, and the VPN if
  # you turned on "Connect at startup".
  systemd.services.sakura-net = {
    description = "Sakura network & privacy settings";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "systemd-resolved.service" "tor.service" "tailscaled.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${sakuraNetBin} boot";
    };
  };
}
