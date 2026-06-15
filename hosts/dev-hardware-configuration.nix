# PLACEHOLDER hardware configuration. See prod-hardware-configuration.nix.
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
