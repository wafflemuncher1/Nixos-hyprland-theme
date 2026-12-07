# ╔══════════════════════════════════════════════════════════════════╗
# ║  Sakura — settings bridge                                        ║
# ║                                                                  ║
# ║  Reads ../sakura.json (written by the settings app / `sakura` CLI)║
# ║  and turns it into real NixOS config. Nobody has to edit Nix to  ║
# ║  add an app — the settings app edits the JSON, this does the rest.║
# ║                                                                  ║
# ║  Secrets NEVER go in sakura.json. They live in /etc/sakura/secrets║
# ║  (root-only, outside git) and are read at runtime.               ║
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
  ];

  # Root-only secrets folder (VPN configs, API keys, DNS profile IDs…)
  systemd.tmpfiles.rules = [
    "d /etc/sakura 0755 root root -"
    "d /etc/sakura/secrets 0700 root root -"
  ];
}
