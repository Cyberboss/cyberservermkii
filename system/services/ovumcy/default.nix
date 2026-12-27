{
  pkgs,
  lib,
  inputs,
  config,
  ...
}:
let
  port = 34783;

  package = pkgs.callPackage ./package.nix { src = inputs.ovumcy-web; };

  service-name = "ovumcy";
  state-directory = "/var/lib/${service-name}";
  fence-file-path = "${state-directory}/calendar-feed.fence";
  credential-name = "secret-key";
  usergroup = service-name;

  environment = {
    LISTEN_ADDRESS = "127.0.0.1";
    PORT = toString port;
    COOKIE_SECURE = lib.boolToString true;
    TRUST_PROXY_ENABLED = lib.boolToString true;
    PROXY_HEADER = "CF-Connecting-IP";
    TRUSTED_PROXIES = "127.0.0.1,::1";
    DB_DRIVER = "postgres";
    DATABASE_URL = "postgres://${service-name}@/${service-name}?host=/run/postgresql";
    CALENDAR_FEED_ENABLED = lib.boolToString true;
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
      makeWrapper ${lib.getExe' pkgs.util-linux "runuser"} "$out/bin/${service-name}" ${
        lib.concatStringsSep " \\\n    " (
          lib.mapAttrsToList (
            env-var-name: env-var-value:
            "--set-default ${lib.escapeShellArg env-var-name} ${lib.escapeShellArg (builtins.toString env-var-value)}"
          ) environment
        )
      } --add-flags "-u ${usergroup} -- ${lib.getExe package}"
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
    users.${usergroup} = {
      isSystemUser = true;
      group = usergroup;
    };
    groups.${usergroup} = { };
  };

  secrets.${service-name}.owner = usergroup;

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
      User = usergroup;
      StateDirectory = service-name;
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
