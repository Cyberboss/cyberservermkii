# This file is not necessarily for secrets, but for things that might be considered sensitive or can only be configured locally
{
  # Prevents key services like automatic backups, bluesky federation, and cloudflared from activating when testing backups
  # MUST be disabled for a live system
  backup-restore-safety-key = true;

  # Top-level domain. i.e. example.com
  tld = ...;
}
