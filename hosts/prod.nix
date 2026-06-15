# hosts/prod.nix — standalone host config for the master-prod machine.
# Replace ./prod-hardware-configuration.nix with the output of
# `nixos-generate-config --root /mnt` on the real target box.
{
  config,
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./prod-hardware-configuration.nix
    ../modules/prod.nix
  ];

  networking.hostName = "master-prod";
  system.stateVersion = "26.05"; # TODO: match the version the host was installed with

  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;
  users.users.deploy = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      # TODO: your deploy public key
    ];
  };
  security.sudo.wheelNeedsPassword = false; # for deploy-rs
}
