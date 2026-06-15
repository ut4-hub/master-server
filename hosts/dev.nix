# hosts/dev.nix — standalone host config for the master-dev machine.
# Replace ./dev-hardware-configuration.nix with the real one before deploying.
{
  config,
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./dev-hardware-configuration.nix
    ../modules/dev.nix
  ];

  networking.hostName = "master-dev";
  system.stateVersion = "26.05";

  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;
  users.users.deploy = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      # TODO
    ];
  };
  security.sudo.wheelNeedsPassword = false;
}
