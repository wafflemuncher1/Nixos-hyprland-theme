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

  # The `sakura` command the settings app talks to
  sakuraCli = pkgs.writeShellScriptBin "sakura" (builtins.readFile ./sakura-cli.sh);
in
{
  environment.systemPackages = apps ++ [
    sakuraCli
    pkgs.jq
    pkgs.pciutils       # lspci: graphics card name on the Home page
    pkgs.wl-clipboard   # wl-copy: "Copy specs" button
  ];

  # A copy of the settings this system was built from, so the settings app
  # can tell you when you have changes that still need a rebuild.
  environment.etc."sakura/applied.json".text = builtins.readFile ../sakura.json;

  # Secrets folder: you (wheel) can see WHICH keys exist, but every file
  # inside is root-only, so nobody can read the values without sudo.
  systemd.tmpfiles.rules = [
    "d /etc/sakura/secrets 0750 root wheel -"
  ];
}
