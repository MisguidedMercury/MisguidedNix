{
  description = "MisguidedNix: Hunter's NixOS configuration (unstable) for Midra and Malenia";

  # Denial's binary cache, so the compositor and its Flutter engine download
  # instead of building from source (a source build needs 64 GiB of scratch).
  # Also set system-wide in hosts/common/denial.nix for later rebuilds.
  nixConfig = {
    extra-substituters = [ "https://denial.cachix.org" ];
    extra-trusted-public-keys = [
      "denial.cachix.org-1:wd8YTnvPmugFrtdMJWtR1XdVknR3/g2nmBJkT+vAruo="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # Denial's own docs ask not to make its nixpkgs follow ours: that would
    # change the Flutter engine's cache key. Its NixOS module still builds the
    # compositor against *our* nixpkgs through its overlay.
    denial.url = "github:denialwm/denial";

    droidloom.url = "github:denialwm/droidloom/nixos";
    droidloom.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      disko,
      denial,
      droidloom,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      username = "mercury";
      flakePath = "/home/${username}/Projects/MisguidedNix";

      mkHost =
        hostName: extraModules:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs username flakePath; };
          modules = [
            ./hosts/${hostName}
            { networking.hostName = hostName; }

            disko.nixosModules.disko
            denial.nixosModules.default
            droidloom.nixosModules.default

            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.extraSpecialArgs = { inherit inputs username flakePath; };
              home-manager.users.${username} = import ./home;
            }
          ]
          ++ extraModules;
        };
    in
    {
      nixosConfigurations = {
        Midra = mkHost "Midra" [ ]; # Intel + RTX 3050 Ti laptop (formerly Radahn)
        Malenia = mkHost "Malenia" [ ]; # AMD CPU + Intel Arc B570

        # What the installer puts on a fresh disk: the same hosts with KDE
        # Plasma instead of Denial, so nothing needs compiling from the live
        # USB. After first boot, `update` switches to the full host above
        # (same hostname) and builds Denial on the installed disk.
        Midra-bootstrap = mkHost "Midra" [ { misguided.denial.enable = false; } ];
        Malenia-bootstrap = mkHost "Malenia" [ { misguided.denial.enable = false; } ];
      };

      # `sudo nix run .#install -- <Host>` from the NixOS live ISO.
      packages.${system} = {
        install = pkgs.writeShellApplication {
          name = "misguided-install";
          runtimeInputs = [
            pkgs.curl
            disko.packages.${system}.disko
            pkgs.git
            pkgs.jq
            pkgs.util-linux
            pkgs.nixos-install-tools
          ];
          text = builtins.readFile ./scripts/install.sh;
        };
      };

      apps.${system}.install = {
        type = "app";
        program = "${self.packages.${system}.install}/bin/misguided-install";
      };

      # `nix develop ~/Projects/MisguidedNix#denial`, or automatically through
      # direnv in ~/Projects/Denial/* (set up by `denial-setup`).
      devShells.${system} = {
        denial = import ./shells/denial.nix { inherit pkgs; };
        flutter = import ./shells/flutter.nix { inherit pkgs; };
        default = self.devShells.${system}.denial;
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
