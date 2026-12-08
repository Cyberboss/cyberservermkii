{ globals, ... }: {
  imports = [
    ./users
    ./services

    ./admin.nix
    ./motd.nix
    ./nix.nix
    ./state-version.nix
  ];

  boot.loader = {
    systemd-boot = {
      configurationLimit = 3;
      enable = true;
    };
    efi.canTouchEfiVariables = true;
  };

  networking = {
    hostName = globals.hostName;
    nftables.enable = true;
    useNetworkd = true;
  };

  time.timeZone = "America/Toronto";

  i18n.defaultLocale = "en_CA.UTF-8";

  services = {
    resolved.enable = true;
    logrotate = {
      enable = true;
      settings.var-log-recursive = {
        files = [
          "/var/log/*.log"
          "/var/log/*/*.log"
          "/var/log/*/*/*.log"
        ];
        frequency = "monthly";
        rotate = 1;
        missingok = true;
        notifempty = true;
      };
    };
  };

  security.sudo-rs.enable = true;
}
