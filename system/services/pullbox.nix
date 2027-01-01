{ globals, ... }:
let
  service-port = 3537;
  subdomain = "pullbox";

  path = globals.emergency-pullbox-filesystem-path;
in
{
  imports = [
    ../modules/cloudflared.nix
    ../modules/caddy.nix
  ];

  cloudflared.${subdomain}.port = service-port;

  services.caddy.virtualHosts.":${toString service-port}".extraConfig = ''
    handle "/{$EMERGENCY_PULLBOX_SECRET_SUBPATH}" {
      root * "{$EMERGENCY_PULLBOX_SECRET_FILESYSTEM_PATH_DIRECTORY}"
      rewrite * "/{$EMERGENCY_PULLBOX_SECRET_FILESYSTEM_PATH_DIRECTORY}"
      file_server
    }

    handle {
      respond 404
    }
  '';
}
