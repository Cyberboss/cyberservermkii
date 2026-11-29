{ config, ... }: {
  systemd.services.nix-store-verify = {
    description = "Verify and repair Nix store contents";
    serviceConfig = {
      Type = "oneshot";
      ExecStart =
        "${config.nix.package}/bin/nix-store --verify --check-contents --repair";
      IOSchedulingClass = "idle";
    };
  };

  systemd.timers.nix-store-verify = {
    description = "Daily Nix store verification";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 02:00:00";
      Persistent = true;
    };
  };
}
