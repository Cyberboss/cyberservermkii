{ globals, pkgs, ... }: {
  systemd.services."getty@tty1".enable = false;

  services = {
    xserver.enable = false;
    openssh = {
      enable = true;
      settings = {
        KbdInteractiveAuthentication = true;
        AuthenticationMethods = "publickey,keyboard-interactive";
      };
    };
    fail2ban = {
      enable = true;
      maxretry = 5;
      bantime-increment.enable = true;
      ignoreIP = [
        "${globals.subnet-16}.0.0/16"
        "${globals.backup-restore-subnet-16}.0.0/16"
      ];
    };
  };

  security.pam.services.sshd.googleAuthenticator = {
    enable = true;
    allowNullOTP = true;
  };

  environment.systemPackages = [ pkgs.google-authenticator ];
}
