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
      rm $out/bin/yt-dlp
      cat << 'EOF' > $out/bin/yt-dlp
      #!${pkgs.runtimeShell}
      set -euo pipefail

      SECRET_PATH=${lib.escapeShellArg config.secrets.yt-dlp.cookies.path}
      WRITABLE_COOKIES="$STATE_DIRECTORY/cookies.txt"

      ${lib.getExe' pkgs.coreutils "mkdir"} -p "$STATE_DIRECTORY"

      # Seed or refresh the writable copy if missing or if the secret was updated
      if [ ! -e "$WRITABLE_COOKIES" ]; then
        ${lib.getExe' pkgs.coreutils "install"} -m 600 "$SECRET_PATH" "$WRITABLE_COOKIES"
      fi

      exec ${lib.getExe pkgs.yt-dlp} --cookies "$WRITABLE_COOKIES" "$@"
      EOF
      chmod +x $out/bin/yt-dlp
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
