{ globals, ... }: {
  imports = [
    ./state-version.nix

    ./users
    ./media

    ./admin.nix
    ./bluesky.nix
    ./croc.nix
    ./forgejo.nix
    ./keys.nix
    ./motd.nix
    ./nix.nix
    ./resonite.nix
    ./samba.nix
    ./ssh.nix
    ./store-verify.nix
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
    networkmanager.enable = true;
    nftables.enable = true;
  };

  time.timeZone = "America/Toronto";

  i18n.defaultLocale = "en_CA.UTF-8";

  services.logrotate = {
    enable = true;
    settings.var-log-recursive = {
      files = [ "/var/log/*.log" "/var/log/*/*.log" "/var/log/*/*/*.log" ];
      frequency = "monthly";
      rotate = 1;
      missingok = true;
      notifempty = true;
    };
  };

  security.sudo-rs.enable = true;
}
