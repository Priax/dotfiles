{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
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
      home-manager,
      zephyr-nix,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      myModules = [
        ./nix/scripts.nix
        ./nix/fcitx.nix
        ./nix/kde.nix
        ./nix/firefox.nix
      ];
      mkHome =
        {
          system,
          username,
          homeDirectory,
          extraModules ? [ ],
          genericLinux ? false,
        }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs.dotfiles = "${homeDirectory}/delivery/dotfiles";
          modules = [
            ./home.nix
            {
              home = {
                inherit username homeDirectory;
                backupFileExtension = "bak";
              };
              targets.genericLinux.enable = genericLinux;
            }
          ]
          ++ extraModules;
        };
    in
    {
      homeConfigurations = {
        "priax@faith" = mkHome {
          inherit system;
          username = "priax";
          homeDirectory = "/home/priax";
          extraModules = myModules;
          genericLinux = true;
        };
        "priax@sylvestre" = mkHome {
          system = "aarch64-darwin";
          username = "priax";
          homeDirectory = "/Users/priax";
        };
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
        ladybird = pkgs.callPackage ./nix/pkgs/ladybird.nix { };
        udev-hid-bpf = pkgs.callPackage ./nix/pkgs/udev-hid-bpf.nix { };
        hid-bpf-ack05 = pkgs.callPackage ./nix/pkgs/hid-bpf-ack05.nix {
          inherit (pkgs.linuxPackages_latest) kernel;
        };
      };

      nixosConfigurations.faith = nixpkgs.lib.nixosSystem {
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
