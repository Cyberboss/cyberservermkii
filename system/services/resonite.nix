{
  pkgs,
  lib,
  inputs,
  config,
  globals,
  ...
}:
let
  secrets = config.secrets.resonite;
  dotnet_10 = pkgs.dotnetCorePackages.dotnet_10;
  rml-stressless-headless = {
    name = "StresslessHeadless";
    src = pkgs.fetchFromCodeberg {
      owner = "Raidriar";
      repo = "StresslessHeadless";
      rev = "2.2.1";
      hash = "sha256-CWArSJLbkKEkmmZHVggqJtIxqsFeB0rd7V1SF8RGuoY=";
    };
    environment-statement = headless-path: "ResonitePath=${headless-path}/../";
    dotnet = dotnet_10;
  };
  rml-headless-tweaks = {
    name = "HeadlessTweaks";
    src = pkgs.fetchFromGitHub {
      owner = "Cyberboss";
      repo = "HeadlessTweaks";
      rev = "8393bd97d2a026f33d2198ebef36f9e10f642c92";
      hash = "sha256-M8VB+9C6eec5K2gLyxKAlzycHhKtBBXpD9cBS86yBaU=";
    };
  };
  rml-fastsync = {
    name = "FastSync";
    src = pkgs.fetchFromForgejo {
      domain = "codeberg.org";
      owner = "Raidriar";
      repo = "FastSync";
      rev = "1.1.0";
      hash = "sha256-677XO0AfvJqAdzlKuoWvduHVax+wPzprPRWFZ1xZF3Q=";
    };
    dotnet = dotnet_10;
  };
  rml-joinverifier-whitelist = {
    name = "CustomJoinVerifierWhitelist";
    src = pkgs.fetchFromGitHub {
      owner = "Cyberboss";
      repo = "CustomJoinVerifierWhitelist";
      rev = "v1.1.2";
      hash = "sha256-+i1nZuHlK0yNzfXp/Q+HF26nBNwpb72X62DCnF67IPo=";
    };
  };

  quic-port-dominions-flat = 23845;
  quic-port-outcast = 23846;
  quic-port-backrooms = 23847;

  jsonFormat = pkgs.formats.json { };

  DominionsFlat = "<color=#0900BDFF>Dominion</color>'s Flat";
  DominionsFlatNoRtf = "Dominion's Flat";

  DominionsUserId = "U-1jLFy9ehNjs";

  away-kick-minutes = 15;

  generate-rml-config =
    name: values:
    "${
      pkgs.runCommand "copy-${name}-config-json" { } ''
        
        
                        mkdir -p $out/etc
                        cp ${
                          jsonFormat.generate "${name}.json" {
                            version = "1.0.0";
                            values = values;
                          }
                        } $out/etc/${name}.json
      ''
    }/etc/${name}.json";

  joinverifier-whitelist-config = generate-rml-config "CustomJoinVerifierWhitelist" {
    Enabled = true;
    "Whitelist User IDs" = [ DominionsUserId ];
  };

  tweaks-config = generate-rml-config "HeadlessTweaks" {
    DiscordLinkToSession = false;
    PermissionLevels = {
      "${DominionsUserId}" = "Owner";
    };
    WorldScopedPermissions = {
      U-The-Honeybee = {
        "${DominionsFlatNoRtf}" = "Moderator";
      };
      U-Charizmare = {
        "${DominionsFlatNoRtf}" = "Moderator";
      };
      U-hartofstone = {
        "${DominionsFlatNoRtf}" = "Moderator";
      };
      U-Cloud-Jumper = {
        OutCast = "Moderator";
      };
      # Seyfert
      U-1iHTvyAEdSi = {
        OutCast = "Moderator";
      };
    };
    DisableInteractivePrompt = true;
  };

  stressless-config = generate-rml-config "StresslessHeadless" { };

  update-reason-file-path = config.services.resonite-dominion.update-reason-file-path;
  pre-system-update-script = pkgs.writeShellScriptBin "resonite-pre-system-update-script.sh" ''
    
    
                set -uxo pipefail
    
                echo "Operating System Update" > "${update-reason-file-path}" 2>/dev/null || true
  '';
  post-system-update-script = pkgs.writeShellScriptBin "resonite-post-system-update-script.sh" ''
    
    
                set -euxo pipefail
    
                rm -f "${update-reason-file-path}"
  '';
  resonite-ip-update-watch-script = pkgs.writeShellScriptBin "resonite-ip-update-watch-script.sh" ''
    
    
                set -uxo pipefail
    
                if [ ! -f "${update-reason-file-path}" ]; then
                  echo "IP Address Reassigned" > "${update-reason-file-path}"
                  chmod 666 "${update-reason-file-path}"
                fi
  '';
in
{
  imports = [
    ../modules/secrets
    ../modules/update-dependencies.nix
    ../modules/wan.nix

    inputs.resonite-headless.nixosModules.default
    inputs.resonite-dominion.nixosModules.default
  ];

  update-dependencies.resonite = {
    pre = lib.getExe pre-system-update-script;
    post = lib.getExe post-system-update-script;
  };

  secrets.resonite.owner = lib.mkIf (
    !globals.backup-restore-safety-key
  ) config.services.resonite-headless.username;

  systemd.services = {
    resonite-headless.serviceConfig = {
      after = [ "update-wan-ip.service" ];
      requires = [ "update-wan-ip.service" ];
    };
    resonite-ip-update-watch = {
      description = "Watches ${config.wan-ip-file}.service to generate a 'IP Address Reassigned' update reason";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe resonite-ip-update-watch-script;
      };
      before = [ "update-wan-ip.service" ];
      wantedBy = [ "update-wan-ip.service" ];
      after = [ "resonite-dominion.service" ];
      bindsTo = [ "resonite-dominion.service" ];
    };
  };

  networking.firewall.allowedUDPPorts = [
    quic-port-dominions-flat
    quic-port-outcast
    quic-port-backrooms
  ];
  services = {
    resonite-dominion = {
      enable = true;
      shutdown-seconds = 600;
    };
    resonite-headless = {
      harmony-override = pkgs.fetchurl {
        url = "https://github.com/resonite-modding-group/ResoniteModLoader/releases/download/5.0.4/0Harmony.dll";
        hash = "sha256-AwFJASOBjweE382XeH+2K3/VsZkAVZRLmIJpWXN5Kmg=";
      };
      enable = !globals.backup-restore-safety-key;
      quic-wan-ip-file = config.wan-ip-file;
      depotdownloader-env-file = secrets.depotdownloader.path;
      enable-rml = false;
      disable-ready-notify = false;
      use-cloudflare-proxy = true;
      auto-update-interval = "5m";
      rml-mod-sources = [
        rml-stressless-headless
        rml-headless-tweaks
        rml-fastsync
        rml-joinverifier-whitelist
      ];
      additional-restart-triggers = secrets.credentials.restartTriggers;
      rml-configs = [
        tweaks-config
        stressless-config
        joinverifier-whitelist-config
      ];
      credentials-file = secrets.credentials.path;
      config-json = {
        allowedUrlHosts = [ "ws://localhost:24444" ];
        startWorlds = [
          {
            "$schema" =
              "https://raw.githubusercontent.com/Yellow-Dog-Man/JSONSchemas/main/schemas/HeadlessConfig.schema.json";
            sessionName = DominionsFlat;
            customSessionId = "U-1nPiX9NfQQ4:DominionsFlat";
            accessLevel = "ContactsPlus";
            description = "Dominion's personal hideaway. Come say hello!";
            forcePorts.quic = quic-port-dominions-flat;
            hideFromPublicListing = false;
            tags = [
              "after"
              "glow"
              "cozy"
              "cyberpunk"
              "home"
              "apartment"
              "social"
              "afterglow"
              "after glow"
              "dominion"
              "flat"
              "memes"
              "workshop"
              "quic"
            ];
            loadWorldUrl = "resrec:///G-1nmN4fjhq9g/R-01a11870-bb8f-74f6-ac13-42de846e83d6";
            defaultUserRoles = {
              Charizmare = "Admin";
              Chromata = "Builder";
              Dominion = "Admin";
              HamoCorp = "Builder";
              "The Honeybee" = "Admin";
              hartofstone = "Admin";
              GrandpaVape = "Builder";
              "ItsAPuddin" = "Builder";
              Jinxtiest = "Builder";
              Lamp = "Builder";
              ManiaDeluxe = "Builder";
              Seyfert = "Builder";
              Shywizz = "Builder";
              SvenTheRedPanda = "Builder";
              VirisTheDragon = "Builder";
              Water = "Builder";
              Zandario = "Builder";
            };
            autoInviteUsernames = [ ];
            inviteRequestHandlerUsernames = [ "Dominion" ];
            autoInviteMessage = "Astral connection re-established.";
            idleRestartInterval = 14400;
            awayKickMinutes = away-kick-minutes;
            saveOnExit = false;
            autoSleep = true;
            enableResoniteLink = false;
          }
          {
            "$schema" =
              "https://raw.githubusercontent.com/Yellow-Dog-Man/JSONSchemas/main/schemas/HeadlessConfig.schema.json";
            sessionName = "OutCast";
            customSessionId = "U-1nPiX9NfQQ4:OutCast";
            accessLevel = "RegisteredUsers";
            description = "World by WispyWoo, Ported to Resonite by Seyfert & Cloud_Jumper, Headless provided by Dominion.";
            forcePorts.quic = quic-port-outcast;
            hideFromPublicListing = true;
            tags = [ "quic" ];
            loadWorldUrl = "resrec:///G-1nmN4fjhq9g/R-019f161a-6d7c-77a1-809a-fe40fcca0da9";
            defaultUserRoles = {
              Dominion = "Admin";
              Seyfert = "Admin";
              Cloud_Jumper = "Admin";
              kittysquirrel = "Builder";
              LillyCatbean = "Builder";
            };
            awayKickMinutes = away-kick-minutes;
            autoInviteUsernames = [ ];
            inviteRequestHandlerUsernames = [ "Seyfert" ];
            autoInviteMessage = "OutCast Online";
            idleRestartInterval = 14400;
            saveOnExit = false;
            autoSleep = true;
            enableResoniteLink = false;
          }
        ];
      };
    };
  };
}
