{
  description = "Sakura: a NixOS + Hyprland desktop";

  inputs = {
    # Main package source (rolling)
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Stable branch — only used for packages that are broken on unstable (Wireshark)
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";

    # FROZEN on purpose: the April 30 nixpkgs, which has Hyprland 0.54.3.
    # Hyprland 0.57+ dropped hyprlang (.conf) configs and only reads Lua.
    # The commit is in the URL, so `nix flake update` will never move this one.
    nixpkgs-hyprland.url = "github:nixos/nixpkgs/15f4ee454b1dce334612fa6843b3e05cf546efab";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-desktop = {
      url = "github:nmcbride/claude-desktop-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs:
  let
    # Who and what this computer is: set in sakura.json ("user", "host"),
    # so nothing personal is hardcoded anywhere else.
    sakura = builtins.fromJSON (builtins.readFile ./sakura.json);
    user = sakura.user or "sakura";
    host = sakura.host or "sakura";
  in {
    nixosConfigurations.${host} = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs user host; };
      modules = [
        ./configuration.nix

        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit user host; };
          home-manager.users.${user} = import ./home.nix;
        }

        inputs.claude-desktop.nixosModules.default
        {
          programs.claude-desktop.enable = true;
          programs.claude-desktop.cowork.kvmUsers = [ user ];
        }
      ];
    };
  };
}
