# PLACEHOLDER hardware configuration.
# Generate the real one on the target box via:
#   nixos-generate-config --root /mnt
# and copy it here. Until then the host config evaluates but won't deploy.
{ config, lib, pkgs, modulesPath, ... }:
{
  imports = [ ];
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };
  nixpkgs.hostPlatform = "x86_64-linux";
}
