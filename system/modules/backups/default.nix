{
  pkgs,
  lib,
  config,
  globals,
  ...
}:
let
  cfg = config.backups;
  unique-paths =
    accessor:
    lib.lists.uniqueStrings (
      lib.lists.flatten (builtins.attrValues (lib.mapAttrs (name: value: (accessor value)) cfg))
    );
  paths = unique-paths (entry: entry.paths);
  exclude = unique-paths (entry: entry.exclude);
  script-aggregator =
    selector:
    builtins.filter (x: x != null) (
      builtins.attrValues (lib.mapAttrs (name: value: (selector value)) cfg)
    );
  all-pre-scripts = script-aggregator (x: x.pre);
  all-post-scripts = script-aggregator (x: x.post);
  all-restore-services = lib.lists.uniqueStrings (
    lib.lists.flatten (builtins.attrValues (lib.mapAttrs (name: value: value.restore-services) cfg))
  );
  all-restore-services-suffixed = map (service-name: "${service-name}.service") all-restore-services;
  all-restore-scripts = script-aggregator (x: x.restore-script);
  to-env-file = (
    file-name: attrset:
    pkgs.writeText file-name (
      lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "${name}=${value}") attrset)
    )
  );
  script-template =
    name: array:
    if array != [ ] then
      lib.getExe (
        pkgs.writeShellScriptBin name ''
          set -euxo pipefail

          if [ "$EUID" -ne 0 ]; then
              echo "Please run as root or with sudo."
              exit 1
          fi

          scripts=(
              "${(builtins.concatStringsSep ''
                "
                "'' array)}"
          )

          pids=()

          for script in "''${scripts[@]}"; do
              # Run the script in the background
              $script &

              # Capture the PID of the last backgrounded process and store it
              pids+=($!)
          done

          exit_code=0
          for i in "''${!pids[@]}"; do
            if ! wait "''${pids[$i]}"; then
              echo "Script failed: ''${scripts[$i]}" >&2
              exit_code=1
            fi
          done

          if [ $exit_code -ne 0 ]; then
            echo "One or more scripts failed." >&2
            exit 1
          fi
        ''
      )
    else
      null;

  requiredListOf =
    elemType:
    (lib.types.listOf elemType)
    // {
      emptyValue = { };
    };

  pre-script = script-template "backup-prepare.sh" all-pre-scripts;
  post-script = script-template "backup-cleanup.sh" all-post-scripts;
  restore-script-core = script-template "backup-restore-core.sh" all-restore-scripts;

  secrets = config.secrets.restic;

  test-backups-service-name = "backups-test";
  backups-test-state-directory = "/var/lib/${test-backups-service-name}";
  backups-test-state-file = "${backups-test-state-directory}/${
    (import ./tested-hash-file.nix) { inherit config globals; }
  }";
  backups-test-script = lib.getExe (
    pkgs.writeShellScriptBin "backups-test.sh" ''
      set -euxo pipefail

      if [ "$EUID" -ne 0 ]; then
          echo "Please run as root or with sudo."
          exit 1
      fi

      ${pkgs.util-linux}/bin/wall "Backups test running..."

      rm -rf ${backups-test-state-directory}

      trap '${post-script}' EXIT

      ${pre-script}

      trap - EXIT

      ${post-script}

      mkdir -p ${backups-test-state-directory}
      touch ${backups-test-state-file}
    ''
  );
  restic-command = "${lib.getExe pkgs.restic} --password-file ${secrets.password.path} --repository-file ${secrets.repository.path}";
  restore-command =
    dry-run:
    "${restic-command} restore --target / --ownership-by-name ${
      if dry-run then "--dry-run" else "--verify"
    } latest";
  restore-script = pkgs.writeShellScriptBin "backup-restore-YES-REALLY_FOR_REALZ_NOT_A_DRILL" ''
    set -euxo pipefail

    if [ "$EUID" -ne 0 ]; then
        echo "Please run as root or with sudo."
        exit 1
    fi

    systemctl stop ${builtins.concatStringsSep " " all-restore-services}

    read -p "Press enter to perform dry-run..."

    set -a
    set +x
    source ${secrets.environment.path}
    set -x
    set +a

    ${restore-command true}

    read -p "Press enter to !!!!DELETE CURRENT DATA!!!! and restore..."

    read -p "!!!!!!!ARE YOU SURE?????!!!!!!!"

    ${lib.concatMapStringsSep "\n" (path: "rm -rf ${path}/*") paths}
    ${restore-command false}
    ${restore-script-core}

    read -p "Restoration complete. If this is a real restore, remove the safety key afterwards and rebuild the system. Press enter to reboot..."

    reboot
  '';
  restic-configured = pkgs.writeShellScriptBin "restic" ''
    set -euxo pipefail

    if [ "$EUID" -ne 0 ]; then
        echo "Please run as root or with sudo."
        exit 1
    fi

    set -a
    set +x
    source ${secrets.environment.path}
    set -x
    set +a

    exec ${restic-command} "$@"
  '';
in
{
  options.backups = lib.mkOption {
    description = ''
      Backup specifications.
    '';
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }: {
          options = {
            restore-services = lib.mkOption {
              type = requiredListOf lib.types.nonEmptyStr;
              example = [ "some-service" ];
              description = ''
                Service names that must stop before a restore.
              '';
            };
            restore-script = lib.mkOption {
              type = lib.types.nullOr lib.types.nonEmptyStr;
              default = null;
              description = ''
                Script performing restore actions taking the restore root as input
              '';
            };
            pre = lib.mkOption {
              type = with lib.types; nullOr nonEmptyStr;
              default = null;
              example = "/path/to/script.sh";
              description = ''
                The script to run that must complete before the backup begins. These scripts run in parallel
              '';
            };
            paths = lib.mkOption {
              type = lib.types.listOf lib.types.nonEmptyStr;
              example = [
                "/var/logs/some-service"
                "/home/some-service/data"
                "/some-service"
              ];
              description = ''
                Paths to backup
              '';
              default = [ ];
            };
            exclude = lib.mkOption {
              type = lib.types.listOf lib.types.nonEmptyStr;
              example = [
                "/var/libs/do-not-backup.file"
              ];
              description = ''
                Paths to exclude from backup.
              '';
              default = [ ];
            };
            post = lib.mkOption {
              type = with lib.types; nullOr nonEmptyStr;
              default = null;
              example = "/path/to/script.sh";
              description = ''
                The script to run that must complete before the backup begins. These scripts run in parallel
              '';
            };
          };
        }
      )
    );

    example = {
      some-service = {
        restore-services = [ "some-systemd-service" ];
        pre = "/pre/backup/script.sh";
        paths = [
          /backup/path/1
          /backup/path/2
        ];
        post = "/post/backup/script.sh";
      };
    };
  };

  imports = [ ../secrets ];

  config = {
    environment.systemPackages = [
      restore-script
      restic-configured
    ];
    users = {
      users.restic = {
        group = "restic";
        isSystemUser = true;
      };
      groups.restic = { };
    };

    security.wrappers.restic = {
      source = lib.getExe pkgs.restic;
      owner = "restic";
      group = "restic";
      permissions = "u=rx,g=,o=";
      capabilities = "cap_dac_read_search+ep";
    };

    services.restic.backups.primary = lib.mkIf (!globals.backup-restore-safety-key) {
      initialize = true;
      paths = paths;
      exclude = exclude;
      package = pkgs.writeShellScriptBin "restic" ''
        set -euxo pipefail

        export RESTIC_CACHE_DIR=/var/cache/restic-backups-primary-wrapped
        mkdir -p /var/cache/restic-backups-primary-wrapped
        chown -R restic:restic /var/cache/restic-backups-primary-wrapped
        exec ${pkgs.util-linux}/bin/runuser -m -u restic -- ${config.security.wrapperDir}/restic "$@"
      '';
      timerConfig = {
        OnCalendar = "*-*-* 06:00:00";
        Persistent = true;
      };

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 6"
        "--keep-yearly 1"
      ];

      repositoryFile = secrets.repository.path;
      passwordFile = secrets.password.path;
      environmentFile = secrets.environment.path;
      backupPrepareCommand = pre-script;
      backupCleanupCommand = post-script;

      extraOptions = [ "--compression=max" ];
    };

    systemd.services = {
      restic-backups-primary.after = all-restore-services-suffixed;
      "${test-backups-service-name}" = lib.mkIf (!globals.backup-restore-safety-key) {
        description = "Backups test service. Runs backup pre and post actions without performing the restic operations.";
        unitConfig.ConditionPathExists = "!${backups-test-state-file}";

        serviceConfig = {
          Type = "oneshot";
          RuntimeDirectory = test-backups-service-name;
          StateDirectory = test-backups-service-name;
          ExecStart = backups-test-script;
        };
        wantedBy = [
          "multi-user.target"
          "sysinit-reactivation.target"
        ];
        after = [
          "sysinit-reactivation.target"
        ]
        ++ all-restore-services-suffixed;
        before = [ "restic-backups-primary.service" ];
      };
    };
  };
}
