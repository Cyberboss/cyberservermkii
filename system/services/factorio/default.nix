{
  pkgs,
  lib,
  globals,
  config,
  ...
}:
let
  username-env-var = "FACTORIO_USERNAME";
  token-env-var = "FACTORIO_TOKEN";
  factorio-username = builtins.getEnv username-env-var;
  factorio-token = builtins.getEnv token-env-var;

  enabled = !globals.backup-restore-safety-key && factorio-username != "" && factorio-token != "";

  rcon-port = 23791;

  mkFactorioMod =
    {
      name,
      version,
      hash,
      deps ? [ ],
      optionalDeps ? [ ],
      recommendedDeps ? [ ],
    }:
    let
      modZip = pkgs.stdenvNoCC.mkDerivation {
        name = "${name}_${version}.zip";

        nativeBuildInputs = [ pkgs.cacert ];

        outputHashMode = "flat";
        outputHashAlgo = "sha256";
        outputHash = hash;

        impureEnvVars = [
          username-env-var
          token-env-var
        ];

        buildCommand = ''
          DOWNLOAD_PATH=$(${lib.getExe pkgs.curl} -fsSL "https://mods.factorio.com/api/mods/${name}" | ${lib.getExe pkgs.jq} -er --arg ver "${version}" '.releases[] | select(.version == $ver) | .download_url')
          ${lib.getExe pkgs.curl} -fsSL "https://mods.factorio.com''${DOWNLOAD_PATH}?username=${factorio-username}&token=${factorio-token}" -o "$out"
        '';
      };
    in
    pkgs.factorio-utils.modDrv
      {
        allRecommendedMods = true;
        allOptionalMods = true;
      }
      {
        name = name;
        src = modZip;
        deps = map mkFactorioMod deps;
        optionalDeps = map mkFactorioMod optionalDeps;
        recommendedDeps = map mkFactorioMod recommendedDeps;
      };
  mod-list = builtins.import ./mods.nix { inherit lib; };
in
{
  imports = [
    ../../modules/backups
    ../../modules/secrets
  ];

  config = lib.mkIf enabled {
    nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "factorio-headless" ];

    services.factorio = {
      enable = true;
      openFirewall = true;
      nonBlockingSaving = true;
      extraArgs = [
        "--rcon-port=${toString rcon-port}"
        "--rcon-password=a" # confined to local network
      ];
      mods = map mkFactorioMod mod-list;
      admins = [ "Cyberboss" ];
      allowedPlayers = [
        "Cyberboss"
        "Charizmare"
      ];
    };

    networking.firewall.allowedTCPPorts = [ rcon-port ];

    backups.factorio = {
      restore-services = [ "factorio" ];
      pre = lib.getExe (
        pkgs.writeShellScriptBin "stop-factorio.sh" ''
          set -euxo pipefail

          systemctl stop factorio
        ''
      );
      paths = [ "/var/lib/${config.services.factorio.stateDirName}" ];
      post = lib.getExe (
        pkgs.writeShellScriptBin "start-factorio.sh" ''
          set -euxo pipefail

          systemctl start factorio
        ''
      );
    };
  };
}
