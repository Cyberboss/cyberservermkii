{ lib, pkgs, globals, config, ... }:
let
  update-script-aggregator = selector:
    builtins.filter (x: x != null) (builtins.attrValues
      (lib.mapAttrs (name: value: (selector value))
        config.update-dependencies));
  all-pre-update-scripts = update-script-aggregator (x: x.pre);
  all-post-update-scripts = update-script-aggregator (x: x.post);

  update-post-script = pkgs.writeShellScriptBin "update-system-post.sh" ''
    set -euxo pipefail

    post_scripts=(
        "${
          (builtins.concatStringsSep ''

            "
            "'' all-post-update-scripts)
        }"
    )

    for script in "''${post_scripts[@]}"; do
        $script
    done
  '';

  update-script = pkgs.writeShellScriptBin "update-system" ''
    set -euxo pipefail

    if [ "$EUID" -ne 0 ]; then
        echo "Please run as root or with sudo."
        exit 1
    fi

    pre_scripts=(
        "${
          (builtins.concatStringsSep ''

            "
            "'' all-pre-update-scripts)
        }"
    )

    for script in "''${pre_scripts[@]}"; do
        $script
    done
    trap '${lib.getExe update-post-script}' EXIT

    nix flake update --flake ${globals.flake-path}
    nixos-rebuild switch

    cp ${globals.flake-path}/flake.lock "${globals.flake-lock-backup-path}/flake.$(${pkgs.coreutils}/bin/date --iso-8601=seconds).lock"
  '';

  build-script = pkgs.writeShellScriptBin "build-system" ''
    set -euxo pipefail

    if [ "$EUID" -ne 0 ]; then
        echo "Please run as root or with sudo."
        exit 1
    fi

    nix flake update --flake ${globals.flake-path}
    nixos-rebuild build
  '';

  secrets-leak-script = pkgs.writeShellScriptBin "secrets-leak" ''
    set -euxo pipefail

    if [ "$EUID" -ne 0 ]; then
        echo "Please run as root or with sudo."
        exit 1
    fi

    nix-collect-garbage -d

    journalctl --rotate
    journalctl --vacuum-time=1s
    rm -rf /var/log/journal/*
    rm -rf /run/log/journal/*
    systemctl restart systemd-journald
  '';
in {
  imports = [ ./modules/backups ./modules/update-dependencies.nix ];

  backups.system-configuration = {
    restore-services = [ ];
    paths = [ globals.flake-lock-backup-path globals.host-key-path ];
  };

  environment.systemPackages =
    [ build-script update-script secrets-leak-script ];

  systemd.tmpfiles.settings."flake.lock-backups".${globals.flake-lock-backup-path}.d.mode =
    "0700";

  services.logrotate.settings."${globals.flake-lock-backup-path}/*.lock" = {
    frequency = "monthly";
    rotate = 1;
    missingok = true;
    notifempty = false;
  };
}
