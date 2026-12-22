{
  lib,
  pkgs,
  config,
  ...
}:
let
  yt-dlp-wrapped = pkgs.symlinkJoin {
    name = "yt-dlp-wrapped";
    paths = [ pkgs.yt-dlp ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/yt-dlp \
        --add-flags ${
          lib.escapeShellArg (
            lib.escapeShellArgs [
              "--cookies"
              config.secrets.yt-dlp.cookies.path
              "--replace-in-metadata"
              "artist,album_artist,uploader,channel,creator"
              " - Topic$"
              ""
            ]
          )
        }
    '';
  };

  usergroup = config.yt-dlp.usergroup;
in
{
  imports = [ ./secrets ];

  options.yt-dlp = lib.mkOption {
    type = lib.types.submodule {
      options = {
        path = lib.mkOption {
          type = lib.types.path;
          default = yt-dlp-wrapped;
          description = ''
            yt-dlp with cookies.
          '';
        };
        usergroup = lib.mkOption {
          type = lib.types.nonEmptyStr;
          default = "yt-dlp";
          description = ''
            User and group name to give access to yt-dlp cookies.
          '';
        };
      };
    };
  };
  config = {
    users = {
      groups.${usergroup} = { };
      users.${usergroup} = {
        isSystemUser = true;
        group = usergroup;
      };
    };

    secrets.yt-dlp = {
      owner = usergroup;
      group = usergroup;
    };
  };
}
