{ config, ... }: {
  imports = [ ./secrets ];

  services.caddy.enable = true;

  secrets.caddy = {
    owner = config.services.caddy.user;
    group = config.services.caddy.group;
  };

  systemd.services.caddy.serviceConfig.EnvironmentFile = config.secrets.caddy.environment.path;
}
