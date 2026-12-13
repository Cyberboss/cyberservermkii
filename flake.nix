{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    jellyroller-src = {
      url = "github:LSchallot/JellyRoller/60c111fb709689f2d27f07e474bbbdfa83708f68"; # v1.2.1
      flake = false;
    };
    ovumcy-web = {
      url = "github:ovumcy/ovumcy-web/v2.4.1";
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
    rml-stressless-headless-src = {
      url = "https://codeberg.org/Raidriar/StresslessHeadless/archive/0e2ff45d7be06559457f8707e68be6c68c09ea9d.tar.gz"; # v2.2.1
      flake = false;
    };
    rml-fastsync-src = {
      url = "https://codeberg.org/Raidriar/FastSync/archive/9a07613532e8cab160af04b31880f5d927988f57.tar.gz"; # v1.1.0
      flake = false;
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gitea-mirror = {
      url = "github:Cyberboss/gitea-mirror/DominionFixes"; # Unpin me after https://github.com/RayLabsHQ/gitea-mirror/pull/350 is merged
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{
      self,
      nixpkgs,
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
          "${globals.hostName}" = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";

            specialArgs = { inherit inputs globals; };

            modules = [
              hardware-configuration
              ./system
            ];
          };
        };
    };
}
