{
  lib,
  pkgs,
  ...
}:
pkgs.python3Packages.buildPythonApplication rec {
  pname = "qobuz-dlp";
  version = "1.1.0";
  pyproject = true;

  src = pkgs.fetchPypi {
    pname = "qobuz_dlp";
    inherit version;
    hash = "sha256-vc+dBeI9sek5E2Pr0arkZ3EQxKMll3OqJ8ooxDkU1OM=";
  };

  build-system = [
    pkgs.python3Packages.poetry-core
  ];

  nativeBuildInputs = [
    pkgs.python3Packages.pythonRelaxDepsHook
  ];

  pythonRelaxDeps = [
    "pick"
    "importlib-metadata"
  ];

  dependencies = [
    pkgs.python3Packages.requests
    pkgs.python3Packages.mutagen
    pkgs.python3Packages.beautifulsoup4
    pkgs.python3Packages.tqdm
    pkgs.python3Packages.pick
    pkgs.python3Packages.pathvalidate
    pkgs.python3Packages.colorama
    pkgs.python3Packages.importlib-metadata
  ];

  # Skip tests if they require network access or credentials
  doCheck = false;

  meta = {
    description = "Minimal lossless and hi-res music downloader for Qobuz";
    homepage = "https://github.com/infojunkie/qobuz-dlp.py";
    license = lib.licenses.gpl3Only;
    mainProgram = "qobuz-dlp";
  };
}
