{
  pkgs,
  lib,
  config,
  ...
}:
let
  port = 34783;

  package = pkgs.callPackage ./package.nix { };

  service-name = "ovumcy";
  state-directory = "/var/lib/${service-name}";
  fence-file-path = "${state-directory}/calendar-feed.fence";
  credential-name = "secret-key";

  environment = {
    LISTEN_ADDRESS = "127.0.0.1";
    PORT = toString port;
    COOKIE_SECURE = lib.boolToString true;
    TRUST_PROXY_ENABLED = lib.boolToString true;
    PROXY_HEADER = "CF-Connecting-IP";
    TRUSTED_PROXIES = "127.0.0.1,::1";
    DB_DRIVER = "postgres";
    DATABASE_URL = "postgres://${service-name}@/${service-name}?host=/run/postgresql";
    CALENDAR_FEED_FENCE_PATH = fence-file-path;
    TZ = config.time.timeZone;
    REGISTRATION_MODE = "closed";
    SECRET_KEY_FILE = config.secrets.${service-name}.${credential-name}.path;
  };

  cli-wrapped = pkgs.symlinkJoin {
    name = service-name;
    paths = [ package ];
    nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
    postBuild = ''
      wrapProgram $out/bin/${service-name} \
        ${lib.concatStringsSep " \\\n  " (
          lib.mapAttrsToList (
            k: v: "--set-default ${lib.escapeShellArg k} ${lib.escapeShellArg (toString v)}"
          ) environment
        )}
    '';
  };
in
{
  imports = [
    ../../modules/backups
    ../../modules/secrets

    ../../modules/cloudflared.nix
    ../../modules/postgres.nix
  ];

  cloudflared.${service-name}.port = port;

  backups.ovumcy = {
    restore-services = [ service-name ];
    pre = lib.getExe (
      pkgs.writeShellScriptBin "stop-${service-name}.sh" ''
        set -euxo pipefail

        systemctl stop ${service-name}
      ''
    );
    paths = [ state-directory ];
    exclude = [ fence-file-path ];
    post = lib.getExe (
      pkgs.writeShellScriptBin "start-${service-name}.sh" ''
        set -euxo pipefail

        systemctl start ${service-name}
      ''
    );
  };

  users = {
    users.${service-name} = {
      isSystemUser = true;
      group = service-name;
    };
    groups.${service-name} = { };
  };

  secrets.${service-name}.owner = service-name;

  services.postgresql = {
    ensureDatabases = [ service-name ];
    ensureUsers = [
      {
        name = service-name;
        ensureDBOwnership = true;
      }
    ];
  };

  environment.systemPackages = [ cli-wrapped ];

  systemd.services.${service-name} = {
    description = "Ovumcy Cycle Tracker";

    environment = environment;

    serviceConfig = {
      User = service-name;
      Group = service-name;
      StateDirectory = service-name;
      StateDirectoryMode = "0750";
      WorkingDirectory = state-directory;

      ExecStart = lib.getExe package;

      Restart = "on-failure";
      RestartSec = "5s";

      # Hardening
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
    };

    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
  };
}
