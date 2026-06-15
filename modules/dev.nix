# modules/dev.nix — drop-in development master-server config fragment.
# Expects `ut4-hub` via specialArgs (see prod.nix for details).
#
# Tracks a branch or release tag (the actual ref is set by retagging the
# `:dev` image via .github/workflows/build-and-push.yml).
{
  config,
  lib,
  ut4-hub,
  sops-nix,
  ...
}:
{
  imports = [
    ut4-hub.nixosModules.ut4MasterServer
    sops-nix.nixosModules.sops
  ];

  sops.secrets.mongo-password = {
    sopsFile = ../secrets/dev.yaml;
    owner = "root";
    mode = "0400";
  };

  services.ut4MasterServer = {
    enable = true;
    environment = "Development";
    domain = "master-dev.example.invalid"; # TODO: real domain for dev
    api.image = "ghcr.io/ut4-hub/master-server-api:dev";
    web.image = "ghcr.io/ut4-hub/master-server-web:dev";
    mongo.rootPasswordFile = config.sops.secrets.mongo-password.path;
    api.port = 6000;
    web.port = 6001;
    mongo.port = 26017;
    mongo.dataDir = "/var/lib/ut4-master-server-dev/mongo";
  };
}
