{
  description = "Enkre's personnal flakes";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # 28/12/2026 : PrusaSlicer 2.9.8 (erreur C++ distance_to_squared) et draw.io (npm-lockfile-fix 0.1.1, métadonnées 0.1.0)
    # ne compilent plus sur nixos-unstable 08188e7 : pris de la révision précédente (système du 09/12). À retirer une fois réparés.
    nixpkgs-epingle.url = "github:nixos/nixpkgs/a349d4b3ce421fa2a68b233bf13609665ebf0884";
    hyprland = {
      url = "github:hyprwm/Hyprland";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    stylix.url = "github:danth/stylix";
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence.url = "github:nix-community/impermanence";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    secrets = {
      url = "git+https://github.com/Enkre7/nixos-secrets";
      flake = false;
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };
    luciole = {
      url = "github:noctalia-dev/luciole/cachix";
    };
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    nixosConfigurations = {
      # Custom build
      zirconium = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/zirconium/config.nix

          # Hardware configuration
          inputs.disko.nixosModules.default
          (import ./tools/disko.nix { device = "/dev/nvme0n1"; })
          inputs.nixos-hardware.nixosModules.common-cpu-amd
          inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate
          inputs.nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
          inputs.nixos-hardware.nixosModules.common-pc-ssd

          inputs.lanzaboote.nixosModules.lanzaboote
          inputs.home-manager.nixosModules.default
          inputs.stylix.nixosModules.stylix
          inputs.impermanence.nixosModules.impermanence
        ];
      };
      # Framework 13 AMD
      promethium = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/promethium/config.nix
          
          # Hardware configuration
          inputs.disko.nixosModules.default
          (import ./tools/disko.nix { device = "/dev/nvme0n1"; })
          inputs.nixos-hardware.nixosModules.framework-13-7040-amd

          inputs.lanzaboote.nixosModules.lanzaboote
          inputs.home-manager.nixosModules.default
          inputs.stylix.nixosModules.stylix
          inputs.impermanence.nixosModules.impermanence
        ];
      };
      # Custom ISO image
      customIso = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/customIso/configuration.nix
        ];
      };
    };
  };
}
