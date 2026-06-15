{
  description = "ut4-hub/master-server — GitOps deployment of UT4MasterServer (prod + dev)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    # The upstream flake that defines services.ut4MasterServer.
    ut4-hub = {
      url = "github:ut4-hub/ut4-install";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      ut4-hub,
      sops-nix,
      deploy-rs,
      ...
    }:
    let
      systems = [ "x86_64-linux" ];
    in
    flake-utils.lib.eachSystem systems (
      system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        # Reusable module fragments. Other flakes (e.g. nix-config) can import
        # these to deploy a master-server instance on any host they own.
        # Re-exposed as top-level nixosModules below.

        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.sops
            pkgs.age
            deploy-rs.packages.${system}.deploy-rs
          ];
          shellHook = ''
            echo "ut4-hub/master-server dev shell."
            echo "Available: sops, age, deploy-rs."
          '';
        };
      }
    )
    // {
      nixosModules = {
        # Drop-in module fragments. Import alongside your host config.
        # When importing from another flake, pass `ut4-hub` and `sops-nix`
        # via _module.args or specialArgs.
        prod = import ./modules/prod.nix;
        dev = import ./modules/dev.nix;
      };

      # Example standalone NixOS configurations for true single-flake GitOps.
      # The host hardware/networking is a placeholder — replace
      # ./hosts/<env>/hardware-configuration.nix with the real one (generated
      # by nixos-generate-config on the target box) before deploying.
      nixosConfigurations = {
        master-prod = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [ ./hosts/prod.nix ];
          specialArgs = { inherit ut4-hub sops-nix; };
        };
        master-dev = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [ ./hosts/dev.nix ];
          specialArgs = { inherit ut4-hub sops-nix; };
        };
      };

      # deploy-rs nodes. Activate from CI on push to main (see
      # .github/workflows/deploy.yml) or manually with
      #   nix run github:serokell/deploy-rs -- .#master-prod
      deploy.nodes.master-prod = {
        hostname = "master-prod.example.invalid"; # TODO: real hostname
        profiles.system = {
          user = "root";
          sshUser = "deploy"; # TODO: real deploy user with sudo nixos-rebuild
          path =
            deploy-rs.lib.x86_64-linux.activate.nixos
              self.nixosConfigurations.master-prod;
        };
      };
      deploy.nodes.master-dev = {
        hostname = "master-dev.example.invalid"; # TODO
        profiles.system = {
          user = "root";
          sshUser = "deploy";
          path =
            deploy-rs.lib.x86_64-linux.activate.nixos
              self.nixosConfigurations.master-dev;
        };
      };
    };
}
