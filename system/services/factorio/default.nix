{
  pkgs,
  lib,
  globals,
  config,
  ...
}:
let
  enabled = false && !globals.backup-restore-safety-key && globals.system-previously-built;
  rcon-port = 23791;
  secrets = config.secrets.factorio;

  usernamePath = secrets.username.path;
  tokenPath = secrets.token.path;

  mkFactorioMod =
    {
      name,
      version,
      hash,
    }:
    let
      slug = "${name}_${version}";
      fileName = "${slug}.zip";
      modZip = pkgs.stdenvNoCC.mkDerivation {
        name = "factorio-mod-${slug}";

        nativeBuildInputs = [ pkgs.cacert ];

        outputHashMode = "flat";
        outputHashAlgo = "sha256";
        outputHash = hash;

        __impureHostDeps = [
          usernamePath
          tokenPath
        ];

        buildCommand = ''
          USER="''$(cat ${usernamePath})"
          TOKEN="''$(cat ${tokenPath})"
          DOWNLOAD_PATH=$(${lib.getExe pkgs.curl} -fsSL "https://mods.factorio.com/api/mods/${name}" | ${lib.getExe pkgs.jq} -er --arg ver "${version}" '.releases[] | select(.version == $ver) | .download_url')
          ${lib.getExe pkgs.curl} -fsSL "https://mods.factorio.com''${DOWNLOAD_PATH}?username=$USER&token=$TOKEN" -o "$out"
        '';
      };
    in
    pkgs.runCommand "factorio-mod-${name}-${version}" { } ''
      cp ${modZip} $out/${fileName}
    '';
  mod-list = builtins.import ./mods.nix;
in
{
  imports = [
    ../../modules/backups
    ../../modules/secrets
  ];

  nix.settings.extra-sandbox-paths = [
    usernamePath
    tokenPath
  ];

  environment.systemPackages = [ pkgs.factorio-headless ];
  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "factorio-headless" ];

  services.factorio = lib.mkIf enabled {
    enable = true;
    openFirewall = true;
    nonBlockingSaving = true;
    extraArgs = [
      "--rcon-port=${rcon-port}"
    ];
    mods = map mkFactorioMod mod-list;
    admins = [ "Cyberboss" ];
    allowedPlayers = [
      "Cyberboss"
      "Charizmare"
    ];
  };

  networking.firewall.allowedTCPPorts = [ rcon-port ];

  backups.factorio = lib.mkIf enabled {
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
}
