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
      nixpkgs,
      home-manager,
      zephyr-nix,
      ...
    }:
    let
      myModules = [
        ./nix/scripts.nix
        ./nix/fcitx.nix
        ./nix/kde.nix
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
          modules = [
            ./home.nix
            {
              home.username = username;
              home.homeDirectory = homeDirectory;
              targets.genericLinux.enable = genericLinux;
            }
          ]
          ++ extraModules;
        };
    in
    {
      homeConfigurations = {
        "priax@faith" = mkHome {
          system = "x86_64-linux";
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
      devShells.x86_64-linux.zephyr =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          zephyr = zephyr-nix.packages.x86_64-linux;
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

      packages.x86_64-linux.udev-hid-bpf =
        nixpkgs.legacyPackages.x86_64-linux.callPackage ./nix/pkgs/udev-hid-bpf.nix
          { };

      packages.x86_64-linux.hid-bpf-ack05 =
        nixpkgs.legacyPackages.x86_64-linux.callPackage ./nix/pkgs/hid-bpf-ack05.nix
          {
            kernel = nixpkgs.legacyPackages.x86_64-linux.linuxPackages_latest.kernel;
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
              users.priax.imports = [
                ./home.nix
                ./nix/outils.nix
              ]
              ++ myModules;
            };
          }
        ];
      };
    };
}
