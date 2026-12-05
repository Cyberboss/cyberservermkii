{
  lib,
  pkgs,
  globals,
  config,
  ...
}:
let
  secrets = config.secrets.nix;

  base-experimental-features = [
    "nix-command"
    "flakes"
  ];
in
{
  nixpkgs.overlays = lib.mkIf globals.use-lix [
    (final: prev: {
      inherit (prev.lixPackageSets.stable)
        nixpkgs-review
        nix-eval-jobs
        nix-fast-build
        colmena
        ;
    })
  ];

  nix = {
    gc = {
      automatic = true;
      persistent = true;
      dates = "daily";
      options = "--delete-old";
    };
    package = lib.mkIf globals.use-lix pkgs.lixPackageSets.stable.lix;
    settings = {
      keep-outputs = true;
      keep-derivations = true;
      experimental-features =
        if globals.use-lix then
          base-experimental-features
        else
          base-experimental-features ++ [ "ca-derivations" ];
    };
    extraOptions = ''
      !include ${secrets.github_token_include.path}
    '';
  };
}
