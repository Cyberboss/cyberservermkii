# Exact contents
{
  inputs.remote.url = "github:Cyberboss/cyberservermkii";
  outputs =
    inputs@{ self, remote, ... }:
    let
      hardware-configuration = ./hardware-configuration.nix;
      local-globals = ./local-globals.nix;
    in
    {
      nixosConfigurations = (remote.build-system hardware-configuration local-globals);
    };
}
