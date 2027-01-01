{ lib, ... }:
let
  service-port = 3537;
  subdomain = "pullbox";
in
{
  imports = [
    ../modules/cloudflared.nix
    ../modules/caddy.nix
  ];

  cloudflared.${subdomain}.port = service-port;

  systemd.services.caddy.serviceConfig.ProtectHome = lib.mkForce "read-only";

  services.caddy.virtualHosts.":${toString service-port}".extraConfig = ''
    handle "/{$EMERGENCY_PULLBOX_SECRET_SUBPATH}" {
      root * "{$EMERGENCY_PULLBOX_SECRET_FILESYSTEM_PATH_DIRECTORY}"
      rewrite * "/{$EMERGENCY_PULLBOX_FILENAME}"
      file_server
    }

    handle {
      respond 404
    }
  '';
}
