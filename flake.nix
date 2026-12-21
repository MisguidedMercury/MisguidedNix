{
  description = "MisguidedNix: Hunter's NixOS configuration (unstable) for Midra and Malenia, with the MisguidedMango desktop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      disko,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      username = "mercury";
      flakePath = "/home/${username}/Projects/MisguidedNix";

      mkHost =
        hostName:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs username flakePath; };
          modules = [
            ./hosts/${hostName}
            { networking.hostName = hostName; }

            disko.nixosModules.disko

            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.extraSpecialArgs = { inherit inputs username flakePath; };
              home-manager.users.${username} = import ./home;
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        Midra = mkHost "Midra"; # Intel + RTX 3050 Ti laptop (formerly Radahn)
        Malenia = mkHost "Malenia"; # AMD CPU + Intel Arc B570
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

      # `nix develop ~/Projects/MisguidedNix#quickshell` (the desktop shell's
      # QML), or automatically through direnv in ./mango (its .envrc).
      devShells.${system} = {
        quickshell = import ./shells/quickshell.nix { inherit pkgs; };
        flutter = import ./shells/flutter.nix { inherit pkgs; };
        default = self.devShells.${system}.quickshell;
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
