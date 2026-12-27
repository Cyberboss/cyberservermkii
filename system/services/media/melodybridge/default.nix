{
  pkgs,
  lib,
  globals,
  config,
  inputs,
  ...
}:

let
  port = 9181;

  service-name = "melodybridge";

  state-directory = "/var/lib/${service-name}";

  yt-dlp = config.yt-dlp;

  pkg = pkgs.callPackage ./package.nix {
    inherit lib pkgs inputs;
    yt-dlp = yt-dlp.path;
  };
in
{
  imports = [
    ../../../modules/backups

    ../../../modules/cloudflared.nix
    ../../../modules/flaresolverr.nix
    ../../../modules/yt-dlp.nix
  ];

  # cloudflared.melodybridge-auth-callback.port = port;

  backups.${service-name} = {
    restore-services = [ service-name ];
    pre = lib.getExe (
      pkgs.writeShellScriptBin "stop-${service-name}.sh" ''
        set -euxo pipefail

        systemctl stop ${service-name}
      ''
    );
    paths = [ state-directory ];
    post = lib.getExe (
      pkgs.writeShellScriptBin "start-${service-name}.sh" ''
        set -euxo pipefail

        systemctl start ${service-name}
      ''
    );
  };

  networking.firewall.allowedTCPPorts = [ port ];

  systemd.services.${service-name} = {
    description = "MelodyBridge Music Downloader & Sync Engine";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];

    environment = {
      ASPNETCORE_ENVIRONMENT = "Production";
      ASPNETCORE_URLS = "http://0.0.0.0:${builtins.toString port}";
      MELODYBRIDGE_DB = "${state-directory}/${service-name}.sqlite3";
      FlareSolverr__Url = "http://127.0.0.1:${builtins.toString config.services.flaresolverr.port}";
    };

    serviceConfig = {
      Type = "simple";
      DynamicUser = true;
      SupplementaryGroups = [
        globals.media-group
        yt-dlp.usergroup
      ];
      StateDirectory = service-name;
      CacheDirectory = service-name;
      ExecStart = lib.getExe pkg;
      Restart = "on-failure";
      RestartSec = 5;

      NoNewPrivileges = true;
      ProtectSystem = "full";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      RestrictNamespaces = true;
      RestrictRealtime = true;

      ReadWritePaths = [
        state-directory
        "${globals.media-root}/Music"
      ];
    };
  };
}
