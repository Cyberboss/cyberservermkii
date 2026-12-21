{
  lib,
  pkgs,
  inputs,
  ...
}:

let
  pname = "melodybridge";

  src = inputs.melodybridge-src;

  dotnet = pkgs.dotnetCorePackages.dotnet_8;

  slnFile = "MelodyBridge.sln";
  executableProject = "MelodyBridge.Server";

  nugetDepsIfd =
    let
      name = "${pname}-deps";
    in
    pkgs.stdenvNoCC.mkDerivation {
      pname = "${name}.json";
      inherit src name;

      nativeBuildInputs = [
        dotnet.sdk
        pkgs.nuget-to-json
        pkgs.cacert
      ];

      outputHashMode = "flat";
      outputHashAlgo = "sha256";
      outputHash = "sha256-yPH5j0NTT8v07n9OftFkYfS3Y1JMxg+ryuaK5Ha6T+Q=";

      SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      DOTNET_NOLOGO = "1";
      DOTNET_CLI_TELEMETRY_OPTOUT = "1";
      NUGET_FALLBACK_PACKAGES = "";

      buildPhase = ''
        export HOME=$(mktemp -d)

        dotnet restore "${slnFile}"
        nuget-to-json ./nuget-pkgs > "$out"
      '';

      dontInstall = true;
      dontFixup = true;
    };
in
pkgs.buildDotnetModule {
  inherit
    pname
    src
    ;

  name = pname;

  nugetDeps = "${nugetDepsIfd}";
  dotnet-sdk = dotnet.sdk;
  dotnet-runtime = dotnet.runtime;

  projectFile = slnFile;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  postFixup = ''
    wrapProgram $out/bin/${executableProject} \
      --prefix PATH : ${
        lib.makeBinPath [
          pkgs.yt-dlp
          pkgs.ffmpeg
        ]
      }
  '';

  executables = [ executableProject ];

  meta = with lib; {
    description = "Self-hosted music downloader and Jellyfin sync engine";
    homepage = "https://melodybridge.app";
    license = lib.licenses.agpl3Only;
    mainProgram = executableProject;
  };
}
