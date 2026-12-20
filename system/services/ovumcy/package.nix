{
  lib,
  pkgs,
  src,
  ...
}:

let
  frontend = pkgs.buildNpmPackage {
    inherit src;

    name = "ovumcy-frontend";
    pname = "ovumcy-frontend";

    npmDeps = pkgs.importNpmLock {
      npmRoot = src;
    };

    npmConfigHook = pkgs.importNpmLock.npmConfigHook;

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
  inherit src;

  name = "ovumcy";
  pname = "ovumcy";

  vendorHash = "sha256-C5xE3O9LGh7Qv+4tTflkZmafUp8PTQa18wgTWnrsmh8=";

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
