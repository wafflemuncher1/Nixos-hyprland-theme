{ config, pkgs, lib, ... }:

{
  wayland.windowManager.hyprland = {
    enable = true;
    # Your theme is written in hyprlang (.conf files). Hyprland now defaults to Lua
    # configs on newer setups — pin hyprlang so an update never switches it on you.
    configType = "hyprlang";
    # Use the system's pinned Hyprland 0.54.3 instead of installing the newest one.
    package = null;
    portalPackage = null;
    extraConfig = ''
      source = /etc/nixos/config/sessions/hyprland/hyprland.conf
    '';
  };

  home.packages = with pkgs; [
    rofi
    pavucontrol
    fortune
    wl-screenrec
    alsa-utils
    networkmanager_dmenu
    wl-clipboard
    fd
    qt6.qtmultimedia
    qt6.qt5compat
    qt6.qtwebsockets
    qt6.qtwebengine
    ripgrep
    gtk3
    cava
    cliphist
    tree
    jq
    socat 
    pamixer 
    brightnessctl
    acpi
    iw
    bluez
    libnotify
    networkmanager
    lm_sensors
    bc
    pulseaudio
    ladspaPlugins
    ladspa-sdk
    imagemagick
  ];

  home.sessionVariables.NIXOS_OZONE_WL = "1";

  home.file.".config/hypr/scripts".source = config.lib.file.mkOutOfStoreSymlink "/etc/nixos/config/sessions/hyprland/scripts";	
  # Runs after home-manager links its files, so what we create here stays.
  home.activation.copyHyprConfig = lib.hm.dag.entryAfter ["writeBoundary" "linkGeneration"] ''
      # The repo is the source of truth for these files. (This used --update,
      # which silently skipped any file that had been touched locally, so
      # fixes from updates never arrived.) monitors.conf is yours: it's only
      # copied the first time.
      ${pkgs.rsync}/bin/rsync -a --exclude monitors.conf /etc/nixos/config/sessions/hyprland/config/ $HOME/.config/hypr/config/
      [ -f $HOME/.config/hypr/config/monitors.conf ] || cp /etc/nixos/config/sessions/hyprland/config/monitors.conf $HOME/.config/hypr/config/
      chmod -R u+w $HOME/.config/hypr/config
      # Sakura's look file must exist before Hyprland reads hyprland.conf
      [ -f $HOME/.config/hypr/sakura-look.conf ] || echo "# Made by Sakura settings (Appearance)" > $HOME/.config/hypr/sakura-look.conf
      # Idle/lock/sleep timers are set in Sakura → Display & Power. Replace the
      # old read-only home-manager copy with a normal file Sakura can edit.
      if [ -L $HOME/.config/hypr/hypridle.conf ] || [ ! -f $HOME/.config/hypr/hypridle.conf ]; then
        rm -f $HOME/.config/hypr/hypridle.conf
        cat > $HOME/.config/hypr/hypridle.conf <<'IDLE'
# Made by Sakura settings (Display & Power). Change it there, not here.
general {
    lock_cmd = pgrep -f "quickshell.*Lock\.qml" >/dev/null || quickshell -p ~/.config/hypr/scripts/quickshell/Lock.qml
    before_sleep_cmd = loginctl lock-session
    after_sleep_cmd = hyprctl dispatch dpms on
}
listener {
    timeout = 300
    on-timeout = loginctl lock-session
}
listener {
    timeout = 900
    on-timeout = systemctl suspend
}
IDLE
      fi
  '';
}
