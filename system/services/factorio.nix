{ pkgs, lib, globals, config, ... }: {
  imports = [ ../modules/backups ];

  environment.systemPackages = [ pkgs.factorio-headless ];
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [ "factorio-headless" ];

  services.factorio = {
    enable = true;
    openFirewall = true;
    admins = [ "Cyberboss" ];
    nonBlockingSaving = true;
    allowedPlayers = [ "Cyberboss" "Charizmare" ];
  };

  backups.factorio = {
    restore-services =
      lib.mkIf (!globals.backup-restore-safety-key) [ "factorio" ];
    pre = lib.getExe (pkgs.writeShellScriptBin "stop-factorio.sh" ''
      set -euxo pipefail

      systemctl stop factorio
    '');
    paths = [ "/var/lib/${config.services.factorio.stateDirName}" ];
    post = lib.getExe (pkgs.writeShellScriptBin "start-factorio.sh" ''
      set -euxo pipefail

      systemctl start factorio
    '');
  };
}
