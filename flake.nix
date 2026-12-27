{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-patcher.url = "github:gepbird/nixpkgs-patcher";

    bun2nix = {
      url = "github:nix-community/bun2nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        flake-parts.follows = "flake-parts";
        treefmt-nix.follows = "treefmt-nix";
      };
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
    gitea-mirror = {
      url = "github:RayLabsHQ/gitea-mirror/cbb88a77304de1cc28359a2470a29c2a66652f1c"; # v3.84.1
      inputs = {
        nixpkgs.follows = "nixpkgs";
        bun2nix.follows = "bun2nix";
        flake-utils.follows = "flake-utils";
      };
    };
    jellyroller-src = {
      url = "github:LSchallot/JellyRoller/60c111fb709689f2d27f07e474bbbdfa83708f68"; # v1.2.1
      flake = false;
    };
    melodybridge-src = {
      url = "github:warreth/melodybridge/c5b9320358fe44cbf35f8efa1e686c83ded5b2c6"; # Personal fixes
      flake = false;
    };

    ovumcy-web = {
      url = "github:ovumcy/ovumcy-web/v3.0.1";
      flake = false;
    };

    resonite-headless.url = "github:Cyberboss/resonite-headless-nix";
    resonite-dominion.url = "github:Cyberboss/resonite-dominion";
    rml-headless-tweaks-src = {
      url = "github:Cyberboss/HeadlessTweaks/8393bd97d2a026f33d2198ebef36f9e10f642c92";
      flake = false;
    };
    rml-joinverifier-whitelist-src = {
      url = "github:Cyberboss/CustomJoinVerifierWhitelist/v1.1.2";
      flake = false;
    };
    rml-justletitgo-src = {
      url = "https://forge.moldy.gift/Baplar/Resonite.JustLetItGo/archive/636494db0af10e295dd37816081dfd11407402e8.tar.gz"; # v1.6.0
      flake = false;
    };
    rml-stressless-headless-src = {
      url = "https://codeberg.org/Raidriar/StresslessHeadless/archive/ae7728793c147211fd49be4fa5fec810aca58149.tar.gz"; # v2.2.1 + .NET 11: https://codeberg.org/Raidriar/StresslessHeadless/pulls/2
      flake = false;
    };
    rml-fastsync-src = {
      url = "https://codeberg.org/Raidriar/FastSync/archive/86286d05da03bb945791d724b78302a53c4aa92b.tar.gz"; # v1.1.0 + .NET 11: https://codeberg.org/Raidriar/FastSync/pulls/1
      flake = false;
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    systems.url = "github:nix-systems/triplet";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{
      self,
      nixpkgs-patcher,
      ...
    }:
    {
      build-system =
        hardware-configuration: backup-restore-configuration:
        let
          globals = (
            import ./system/globals.nix {
              inherit backup-restore-configuration;
            }
          );
        in
        {
          "${globals.hostName}" = nixpkgs-patcher.lib.nixosSystem {
            system = "x86_64-linux";

            specialArgs = inputs // {
              inherit inputs globals;
            };

            modules = [
              hardware-configuration
              ./system
            ];
          };
        };
    };
}
