{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-ladybird.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zephyr-nix = {
      url = "github:nix-community/zephyr-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-ladybird,
      home-manager,
      zephyr-nix,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      myModules = [
        ./nix/scripts.nix
        ./nix/firefox.nix
        ./nix/pipewire.nix
      ];
    in
    {
      homeConfigurations."priax@sylvestre" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.aarch64-darwin;
        extraSpecialArgs.dotfiles = "/Users/priax/delivery/dotfiles";
        modules = [
          ./home.nix
          {
            home = {
              username = "priax";
              homeDirectory = "/Users/priax";
              backupFileExtension = "bak";
            };
          }
        ];
      };
      devShells.${system}.zephyr =
        let
          zephyr = zephyr-nix.packages.${system};
        in
        pkgs.mkShell {
          packages = [
            (zephyr.sdk.override { targets = [ "arm-zephyr-eabi" ]; })
            zephyr.pythonEnv
            zephyr.hosttools-nix
            pkgs.cmake
            pkgs.ninja
          ];
          shellHook = ''
            export ZEPHYR_BASE=$HOME/zephyrproject/zephyr
          '';
        };
      formatter.${system} = pkgs.nixfmt-tree;

      packages.${system} = {
        ladybird = nixpkgs-ladybird.legacyPackages.${system}.callPackage ./nix/pkgs/ladybird.nix { };
        ladybird-panneaux =
          nixpkgs-ladybird.legacyPackages.${system}.callPackage ./nix/pkgs/ladybird-panneaux.nix
            { officiel = self.packages.${system}.ladybird; };
        udev-hid-bpf = pkgs.callPackage ./nix/pkgs/udev-hid-bpf.nix { };
        hid-bpf-ack05 = pkgs.callPackage ./nix/pkgs/hid-bpf-ack05.nix {
          inherit (pkgs.linuxPackages_latest) kernel;
        };
      };

      nixosConfigurations.faith = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit (self.packages.${system}) ladybird-panneaux; };
        modules = [
          ./nixos/faith/configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "bak";
              extraSpecialArgs.dotfiles = "/home/priax/delivery/dotfiles";
              users.priax.imports = [
                ./home.nix
                ./nix/hyprland.nix
                ./nix/outils.nix
              ]
              ++ myModules;
            };
          }
        ];
      };
      nixosConfigurations.essai = nixpkgs.lib.nixosSystem {
        modules = [
          ./nixos/essai-hyprland.nix
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs.dotfiles = "/mnt/dotfiles";
            };
          }
        ];
      };
      nixosConfigurations.cle-usb = nixpkgs.lib.nixosSystem {
        modules = [
          ./nixos/cle-usb.nix
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs.dotfiles = "${self}";
            };
          }
        ];
      };
    };
}
