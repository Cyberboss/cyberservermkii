{
  lib,
  pkgs,
  config,
  globals,
  ...
}:
{
  environment.loginShellInit = ''
    echo "== System Login Info =="
    echo "Host:      $HOSTNAME"
    echo "Kernel:    $(uname -r)"
    echo "Uptime:    $(uptime)"
    echo "Memory:    $(free -h | awk '/Mem:/ {print $3 "/" $2}')"
    echo "=== === === === === ==="
    echo ""
    ${lib.getExe pkgs.fortune} | ${lib.getExe pkgs.cowsay} -r
    ${
      if builtins.hasAttr "backups" config then
        ''
          if [ ! -f /var/lib/backups-test/${
            (import ./modules/backups/tested-hash-file.nix) {
              inherit config globals;
            }
          } ]; then
            echo ""
            echo -e "\e[1;31m!!!BACKUP PREPARATION TEST FAILED!!!\e[0m"
          fi
          if systemctl is-failed --quiet '*'; then
            echo ""
            echo -e "\e[1;31m!!!THERE ARE FAILED SYSTEMD UNITS!!!\e[0m"
          fi
        ''
      else
        ""
    }
    ${
      if globals.backup-restore-safety-key then
        ''
          echo ""
          echo -e "\e[1;31m!!!BACKUP RESTORE SAFETY KEY IS TURNED!!!\e[0m"
        ''
      else
        ""
    }
  '';
}
