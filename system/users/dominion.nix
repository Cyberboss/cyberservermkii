{ pkgs, config, ... }: {
  users.users.dominion = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "docker"
      "media"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHje2AKw9RygbHFpf+xgEU7ttg9fmUqOZj6CEjzAJKw7 dominion-eddsa-key-20270101"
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
