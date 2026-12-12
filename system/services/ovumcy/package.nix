{
  lib,
  pkgs,
  ...
}:

let
  version = "2.4.1";

  src = pkgs.fetchFromGitHub {
    owner = "ovumcy";
    repo = "ovumcy-web";
    rev = "v${version}";
    hash = "sha256-2+ghLNIJi4xAsEXKwc4KA30x1R+cXOMXZY0jBXjUbZM=";
  };

  frontend = pkgs.buildNpmPackage {
    inherit version src;

    pname = "ovumcy-frontend";

    npmDepsHash = "sha256-x3tbs4XaWt40kINlGQT2Oh9DNP6wylsshFStgalgNE4=";

    installPhase = ''
      runHook preInstall
      mkdir -p $out

      # Copy built frontend assets (adjust directory if upstream outputs to dist/ instead of web/dist)
      cp -r . $out/
      runHook postInstall
    '';
  };
in
pkgs.buildGoModule {
  inherit version src;

  pname = "ovumcy";

  vendorHash = "sha256-RJorNvLuxKGJmnj81Pcg3pOshT8In5Q7FckeTC6eLWE=";

  subPackages = [ "cmd/ovumcy" ];

  preBuild = ''
    cp -r ${frontend}/* .
  '';

  meta = {
    description = "Self-hosted menstrual cycle tracker";
    homepage = "https://ovumcy.com";
    license = lib.licenses.agpl3Only;
    mainProgram = "ovumcy";
  };
}
