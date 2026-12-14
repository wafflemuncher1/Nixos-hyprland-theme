# ╔══════════════════════════════════════════════════════════════════╗
# ║  Sakura — NixOS system config                                    ║
# ║  Lives in:  ~/nixos/configuration.nix   (/etc/nixos links here)   ║
# ║  Rebuild:   update        (zsh alias)                             ║
# ║  Hyprland/theme stuff is in home.nix + config/, NOT in this file. ║
# ╚══════════════════════════════════════════════════════════════════╝

{ config, pkgs, lib, inputs, user, host, ... }:

let
  system = pkgs.stdenv.hostPlatform.system;
  spicePkgs = inputs.spicetify-nix.legacyPackages.${system};
  # Frozen package set with Hyprland 0.54.3 (see flake.nix). Hyprland, its
  # portal, and the graphics drivers all come from here so they match.
  hyprPkgs = inputs.nixpkgs-hyprland.legacyPackages.${system};
in
{
  imports = [
    ./hardware-configuration.nix
    ./modules/sakura.nix   # Sakura: apps + settings come from sakura.json
    inputs.spicetify-nix.nixosModules.default
  ];

  # ──────────────────────────────────────────────────────────────────
  # BOOT
  # ──────────────────────────────────────────────────────────────────
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 15; # max boot menu entries, keeps /boot from filling up
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  hardware.cpu.amd.updateMicrocode = true;

  # Sakura boot screen: the blossom animation (files in ./config/programs/plymouth/sakura)
  boot.plymouth = {
    enable = true;
    theme = "sakura";
    themePackages = [
      (pkgs.runCommand "plymouth-theme-sakura" { } ''
        mkdir -p $out/share/plymouth/themes/sakura
        cp ${./config/programs/plymouth/sakura}/* $out/share/plymouth/themes/sakura/
        # the animation frames are shared with the login intro (Intro.qml)
        cp ${./config/sessions/hyprland/scripts/quickshell/sakura/assets/boot}/frame-*.png $out/share/plymouth/themes/sakura/
        chmod -R u+w $out/share/plymouth/themes/sakura
        substituteInPlace $out/share/plymouth/themes/sakura/sakura.plymouth --replace-fail "@out@" "$out"
      '')
    ];
  };

  # Start the graphics driver and the boot screen as early as possible, so the
  # animation actually gets to play (without this the screen stays black until
  # the boot is almost over, and you never see it).
  boot.initrd.kernelModules = [ "amdgpu" ];

  # Compressed swap in RAM. This laptop has 6 GB and no swap partition, so
  # when Chrome and friends fill memory Linux had nowhere to put idle pages
  # and kept re-reading programs from disk (high load, everything slow).
  # zram keeps idle memory compressed (usually 2-3x) instead.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
  boot.kernel.sysctl."vm.swappiness" = 100;   # zram is cheap, use it before dropping program code

  # Quiet boot
  boot.consoleLogLevel = 0;
  boot.kernelParams = [
    "quiet"
    "splash"
    "boot.shell_on_fail"
    "loglevel=3"
    "rd.systemd.show_status=false"
    "rd.udev.log_level=3"
    "udev.log_priority=3"
    "amd_pstate=active"
    "tsc=reliable"
    "asus_wmi"
  ];

  # Network tuning (BBR congestion control, bigger buffers)
  boot.kernelModules = [ "tcp_bbr" ];
  boot.kernel.sysctl = {
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.core.default_qdisc" = "fq";
    "net.core.wmem_max" = 1073741824;
    "net.core.rmem_max" = 1073741824;
    "net.ipv4.tcp_rmem" = "4096 87380 1073741824";
    "net.ipv4.tcp_wmem" = "4096 87380 1073741824";
  };

  # ──────────────────────────────────────────────────────────────────
  # HARDWARE / POWER
  # ──────────────────────────────────────────────────────────────────
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    # Graphics drivers frozen to match Hyprland 0.54.3 (a mismatch can crash it)
    package = hyprPkgs.mesa;
    package32 = hyprPkgs.pkgsi686Linux.mesa;
  };

  # power-profiles-daemon handles CPU speed (switch modes in your bar or
  # with `powerprofilesctl set performance`). The old forced "performance"
  # governor was removed because it fought this and drained the battery.
  services.power-profiles-daemon.enable = true;

  services.logind.settings.Login.HandlePowerKey = "ignore";

  # ──────────────────────────────────────────────────────────────────
  # NETWORKING
  # ──────────────────────────────────────────────────────────────────
  networking.hostName = host;   # from sakura.json

  networking.networkmanager = {
    enable = true;
    wifi.powersave = false;
    wifi.scanRandMacAddress = true;
    dns = "systemd-resolved";
  };
  services.resolved.enable = true;

  # Needed for VPNs so the firewall doesn't drop tunnel traffic
  networking.firewall.checkReversePath = false;

  # Proton VPN (WireGuard). Off at boot — start with: sudo systemctl start wg-quick-proton0
  networking.wg-quick.interfaces.proton0 = {
    autostart = false;
    address = [ "10.2.0.2/32" "2a07:b944::2:2/128" ];
    dns = [ "1.1.1.1" "9.9.9.9" ];
    privateKeyFile = "/etc/wireguard/proton.key"; # kept OUTSIDE the git folder on purpose
    mtu = 1280;
    peers = [
      {
        publicKey = "VZghTYxgyeiYtJ8HcBRaOFRnRjqSoNYMHVSoOQLz3gA=";
        allowedIPs = [ "0.0.0.0/0" "::/0" ];
        endpoint = "95.173.217.65:443";
        persistentKeepalive = 25;
      }
    ];
  };

  # Tor, Tailscale, encrypted DNS (incl. NextDNS) and imported VPN profiles
  # are set up by modules/sakura.nix and controlled from
  # Settings → Network & Privacy. Your NextDNS ID is stored as a secret,
  # not in this file.

  # ──────────────────────────────────────────────────────────────────
  # TIME / LANGUAGE
  # ──────────────────────────────────────────────────────────────────
  time.timeZone = (builtins.fromJSON (builtins.readFile ./sakura.json)).timezone or "America/New_York";  # set in sakura.json

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # ──────────────────────────────────────────────────────────────────
  # DESKTOP
  # ──────────────────────────────────────────────────────────────────
  services.xserver.enable = true;
  services.xserver.xkb = {
    layout = "us,ru";
    variant = "";
  };

  # Login screen (GDM) + GNOME as a backup session.
  # If you never pick GNOME at login, you can delete the gnome line later.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.displayManager.defaultSession = "hyprland";   # new users land in Sakura, not GNOME

  # Hyprland pinned to 0.54.3 — the last version we know runs your hyprlang theme.
  programs.hyprland = {
    enable = true;
    package = hyprPkgs.hyprland;
    portalPackage = hyprPkgs.xdg-desktop-portal-hyprland;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  programs.dconf.enable = true;
  environment.pathsToLink = [ "/share/gsettings-schemas" ];

  # Wallpaper daemon (awww is the new name of swww)
  systemd.user.services.awww-daemon = {
    description = "Awww wallpaper daemon";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.awww}/bin/awww-daemon";
      Restart = "always";
      RestartSec = "5";
    };
  };

  fonts.packages = with pkgs; [
    udev-gothic-nf
    noto-fonts
    liberation_ttf
  ];
  fonts.fontconfig = {
    enable = true;
    hinting.style = "slight";
    subpixel.rgba = "rgb";
  };

  # ──────────────────────────────────────────────────────────────────
  # AUDIO / BLUETOOTH / PRINTING
  # ──────────────────────────────────────────────────────────────────
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  services.blueman.enable = true;
  services.printing.enable = true;

  # ──────────────────────────────────────────────────────────────────
  # USER
  # ──────────────────────────────────────────────────────────────────
  users.users.${user} = {        # from sakura.json
    isNormalUser = true;
    description = user;
    extraGroups = [ "networkmanager" "wheel" "video" "wireshark" "adbusers" "libvirtd" ];
    shell = pkgs.zsh;
  };
  users.defaultUserShell = pkgs.zsh;
  programs.zsh.enable = true;
  system.userActivationScripts.zshrc = "touch .zshrc";

  # Passwordless sudo (convenient, but any script you run can do anything)
  security.sudo.extraRules = [
    {
      users = [ user ];
      commands = [ { command = "ALL"; options = [ "NOPASSWD" ]; } ];
    }
  ];

  # Lets root (sudo nixos-rebuild) read your config repo in ~/nixos
  programs.git = {
    enable = true;
    config.safe.directory = [ "/etc/nixos" "/home/${user}/nixos" ];
  };

  # home-manager: rename files it would overwrite to *.backup
  home-manager.backupFileExtension = "backup";

  # ──────────────────────────────────────────────────────────────────
  # PROGRAMS (ones with their own NixOS module)
  # ──────────────────────────────────────────────────────────────────
  programs.firefox.enable = true;

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
  };
  programs.gamemode.enable = true;

  # Wireshark comes from the stable branch (input "nixpkgs-stable" in flake.nix).
  programs.wireshark = {
    enable = true;
    package = inputs.nixpkgs-stable.legacyPackages.${system}.wireshark;
  };

  programs.spicetify = {
    enable = true;
    theme = spicePkgs.themes.starryNight;
    colorScheme = "Galaxy";
    enabledExtensions = with spicePkgs.extensions; [ adblock shuffle ];
    enabledCustomApps = with spicePkgs.apps; [ marketplace ];
  };

  # Run normal Linux binaries (downloaded tools, pip wheels, etc.)
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc
    zlib
    openssl
    glib
    icu
  ];

  virtualisation.libvirtd.enable = true;
  # libvirt keeps an encrypted key for its stored secrets. By default it's
  # locked to the TPM chip, and when the TPM refuses (or the key file is
  # damaged) libvirtd can't start and every rebuild reports "failed".
  # Before libvirtd starts, check the key: if it can't be read, make a new one
  # locked to this computer's own key file instead of the TPM.
  systemd.services.virt-secret-init-encryption = {
    unitConfig.ConditionPathExists = lib.mkForce "";   # always run the check
    serviceConfig.ExecStart = lib.mkForce [
      ""
      (pkgs.writeShellScript "sakura-libvirt-key" ''
        k=/var/lib/libvirt/secrets/secrets-encryption-key
        creds=${pkgs.systemd}/bin/systemd-creds
        mkdir -p /var/lib/libvirt/secrets && chmod 0700 /var/lib/libvirt/secrets
        if [ -s "$k" ] && "$creds" decrypt --name=secrets-encryption-key "$k" - >/dev/null 2>&1; then
          exit 0   # key is fine
        fi
        echo "libvirt secrets key missing or unreadable, making a new one"
        rm -f "$k" "$k.new"
        umask 0077
        ${pkgs.coreutils}/bin/head -c 32 /dev/urandom \
          | "$creds" encrypt --with-key=host --name=secrets-encryption-key - "$k.new" \
          && mv "$k.new" "$k"
      '')
    ];
  };
  systemd.services.libvirtd = {
    wants = [ "virt-secret-init-encryption.service" ];
    after = [ "virt-secret-init-encryption.service" ];
  };
  programs.virt-manager.enable = true;

  services.flatpak.enable = true;

  # ──────────────────────────────────────────────────────────────────
  # PACKAGES
  # ──────────────────────────────────────────────────────────────────
  # Your everyday APPS live in sakura.json now (add/remove them in Sakura
  # settings or with `sakura apps add <name>`). This list is the system base.
  environment.systemPackages = with pkgs; [
    # Terminal tools
    git
    gh
    wget
    python3
    neovim
    btop
    fastfetch
    fzf
    direnv
    killall
    file
    p7zip
    ffmpeg
    zbar
    yq-go
    inotify-tools
    taskwarrior3
    pipes
    cbonsai
    android-tools
    jdk8
    steam-run
    pkgsCross.mingwW64.stdenv.cc

    # Network / privacy
    proton-vpn-cli
    tor
    torsocks
    nextdns
    tailscale
    nmap
    sherlock

    # Desktop / Hyprland helpers
    quickshell
    matugen
    awww
    mpvpaper
    eww
    grim
    slurp
    satty
    swappy
    playerctl
    zenity
    wmctrl
    gpu-screen-recorder
    xdg-desktop-portal-gtk
    gnome-tweaks
    gnome-shell-extensions
  ];

  # ──────────────────────────────────────────────────────────────────
  # NIX SETTINGS
  # ──────────────────────────────────────────────────────────────────
  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  # Weekly cleanup of old system versions. Never touches the one you're on.
  # 30 days = a full month to notice something broke and roll back.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  nix.optimise.automatic = true; # dedupe identical files in the store (saves space)

  system.stateVersion = "25.11"; # don't change this, ever
}
