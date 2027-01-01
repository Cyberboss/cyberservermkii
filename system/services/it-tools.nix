{ pkgs, lib, ... }:
let
  service-name = "it-tools";
  port = 34389;
in
{
  imports = [
    ../modules/caddy.nix
    ../modules/cloudflared.nix
  ];

  cloudflared.${service-name}.port = port;

  services.caddy.virtualHosts.":${builtins.toString port}".extraConfig = ''
    root * ${lib.makeLibraryPath [ pkgs.${service-name} ]}
    encode zstd gzip
    try_files {path} /index.html
    file_server
  '';
}
