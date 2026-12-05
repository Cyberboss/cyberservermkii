{ pkgs, config, ... }: {
  users.users.dominion = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "docker"
      "media"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJNL86w85bS/+5aDj8fe4gZ2obLiiRn+1lXhWA2tX7Jt eddsa-key-20241023"
    ];

    packages = [ pkgs.nix-prefetch-github ];
    hashedPasswordFile = config.secrets.account.passwordHash.path;
  };

  secrets.account.passwordHash.neededForUsers = true;

  imports = [ ../modules/postgres.nix ];

  services.postgresql.ensureUsers = [
    {
      name = "dominion";
      ensureClauses.superuser = true;
    }
  ];
}
