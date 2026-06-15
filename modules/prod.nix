# modules/prod.nix — drop-in production master-server config fragment.
# Expects `ut4-hub` to be passed via specialArgs (the flake outputs do this
# automatically; if you import this from another flake, pass it yourself).
#
# Tracks upstream `main` via the ghcr.io/ut4-hub/master-server-{api,web}:main
# image tags (built by .github/workflows/build-and-push.yml on push to this
# repo).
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
    sopsFile = ../secrets/prod.yaml;
    owner = "root";
    mode = "0400";
  };

  services.ut4MasterServer = {
    enable = true;
    environment = "Production";
    domain = "master-ut4.example.invalid"; # TODO: real domain for prod
    api.image = "ghcr.io/ut4-hub/master-server-api:main";
    web.image = "ghcr.io/ut4-hub/master-server-web:main";
    mongo.rootPasswordFile = config.sops.secrets.mongo-password.path;
  };
}
