{ lib, config, ... }:
let
  service-name = "ntfy";
  usergroup = service-name;
  port = 12384;
in
{
  imports = [
    ../modules/cloudflared.nix
    ../modules/postgres.nix
  ];

  users = {
    users.${usergroup} = {
      isSystemUser = true;
      group = usergroup;
    };
    groups.${usergroup} = { };
  };

  services.postgresql = {
    ensureDatabases = [ service-name ];
    ensureUsers = [
      {
        name = service-name;
        ensureDBOwnership = true;
      }
    ];
  };

  cloudflared.${service-name}.port = port;

  services.ntfy-sh = {
    enable = true;
    settings = {
      base-url = "https://${config.cloudflared.${service-name}.fqdn}";
      listen-http = ":${builtins.toString port}";
      behind-proxy = true;
      database-url = "postgres://${service-name}@/${service-name}?host=/run/postgresql";
      enable-login = true;
      require-login = true;
      enable-signup = false;
      auth-file = "";
      cache-file = "";
    };
  };

  systemd.services.ntfy-sh.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = usergroup;
  };
}
