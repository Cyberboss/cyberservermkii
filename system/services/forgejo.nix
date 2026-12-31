{
  config,
  pkgs,
  globals,
  lib,
  inputs,
  ...
}:
let
  subdomain = "git";
  mirror-subdomain = "git-mirror";
  backup-location = config.services.forgejo.dump.backupDir;
  local-service-url = "http://localhost:${toString local-service-port}";

  local-service-port = config.services.forgejo.settings.server.HTTP_PORT;
  local-mirror-port = config.services.gitea-mirror.port;
  mirror-enabled = config.services.gitea-mirror.enable;
  delete-forgejo-backups = lib.getExe (
    pkgs.writeShellScriptBin "delete-forgejo-backup.sh" ''
      set -euxo pipefail

      shopt -s dotglob
      rm -rf ${backup-location}/*
    ''
  );

  group-name = "forgejo-runner-local-group";
in
{
  imports = [
    ../modules/backups
    ../modules/cloudflared.nix
    ../modules/docker.nix
    ../modules/postgres.nix
    ../modules/secrets

    inputs.gitea-mirror.nixosModules.default
  ];

  networking.firewall.allowedTCPPorts = [ local-service-port ];

  users.groups.${group-name} = { };
  secrets.forgejo-runner.group = group-name;

  cloudflared = {
    "${subdomain}".port = local-service-port;
    "${mirror-subdomain}".port = lib.mkIf mirror-enabled local-mirror-port;
  };

  services = {
    forgejo = {
      enable = true;

      database = {
        createDatabase = true;
        type = "postgres";
      };

      lfs.enable = true;

      settings = {
        actions = {
          ENABLED = true;
          DEFAULT_ACTIONS_URL = "github";
        };
        log.ROOT_PATH = "/var/log/forgejo";
        service.DISABLE_REGISTRATION = true;
        session.COOKIE_SECURE = true;
        server = {
          ROOT_URL = "https://${subdomain}.${globals.tld}";
          HTTP_PORT = 3002;
          SSH_PORT = lib.head config.services.openssh.ports;
        };
        "git.config" = {
          # Prevents background `git gc --auto` (triggered on pushes) from deleting unreachable objects
          "gc.pruneExpire" = "never";
          "gc.reflogExpire" = "never";
          "gc.reflogExpireUnreachable" = "never";
        };
        "git.timeout" = {
          DEFAULT = 36000;
          MIGRATE = 72000;
          MIRROR = 36000;
          CLONE = 36000;
          PULL = 36000;
          GC = 18000;
        };
        "cron.git_gc_repos" = {
          ENABLED = true;
          RUN_AT_START = false;
          SCHEDULE = "@every 168h";
          TIMEOUT = "60s";
          ARGS = "--auto --no-prune";
        };
      };
    };

    forgejo-runner.instances.local = {
      enable = true;
      settings = {
        server.connections.local = {
          uuid = "54adcce0-98c4-44e0-b419-a8356415b48c";
          url = local-service-url;
          token_url = "file://${config.secrets.forgejo-runner.runnerToken.path}";
        };
        runner.labels = [ "ubuntu-latest:docker://node:18-bullseye" ];
      };
    };

    gitea-mirror = {
      enable = true;

      # Perfect chronological order
      mirrorIssueConcurrency = 1;
      mirrorPullRequestConcurrency = 1;

      environmentFile = config.secrets.gitea-mirror.environment.path;
    };
  };

  systemd = {
    services = {
      forgejo.serviceConfig.LogDirectory = "forgejo";
      forgejo-runner-local = {
        serviceConfig.SupplementaryGroups = group-name;
        restartTriggers = config.secrets.forgejo-runner.restartTriggers;
      };
      gitea-mirror = {
        restartTriggers = config.secrets.gitea-mirror.restartTriggers;
        path = [ pkgs.git ];
      };
    };
    timers.forgejo-dump.wantedBy = lib.mkForce [ ];
  };

  backups = {
    forgejo = {
      restore-services = [ "forgejo" ];
      pre = lib.getExe (
        pkgs.writeShellScriptBin "stop-forgejo.sh" ''
          set -euxo pipefail

          systemctl stop forgejo
        ''
      );
      paths = [ config.services.forgejo.stateDir ];
      post = lib.getExe (
        pkgs.writeShellScriptBin "start-forgejo.sh" ''
          set -euxo pipefail

          systemctl start forgejo
        ''
      );
    };
    gitea-mirror = lib.mkIf mirror-enabled {
      restore-services = [ "gitea-mirror" ];
      pre = lib.getExe (
        pkgs.writeShellScriptBin "stop-gitea-mirror.sh" ''
          set -euxo pipefail

          systemctl stop gitea-mirror
        ''
      );
      paths = [ config.services.gitea-mirror.dataDir ];
      post = lib.getExe (
        pkgs.writeShellScriptBin "start-gitea-mirror.sh" ''
          set -euxo pipefail

          systemctl start gitea-mirror
        ''
      );
    };
  };
}
