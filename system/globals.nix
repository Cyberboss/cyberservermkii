{ local-globals }:
let
  media-root = "/media";
  ## CONTEXT DEPENDENT
  realHostName = "cyberservermkii";
  hostName =
    if local-globals.backup-restore-safety-key then "${realHostName}-BACKUPRESTORE" else realHostName;
in
{
  hostName = hostName;

  subnet-16 = "192.168";
  backup-restore-subnet-16 = "172.27";
  ## END CONTEXT DEPENDENT

  use-lix = true;

  flake-path = "/etc/nixos";
  flake-lock-backup-path = "/var/backup/flake-lock";

  host-key-path = "/etc/ssh/ssh_host_ed25519_key";

  media-group = "media";
  media-root = media-root;
  immich-root = "${media-root}/Immich";
  melodybridge-root = "${media-root}/melodybridge";
}
// local-globals
