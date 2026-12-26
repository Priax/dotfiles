{ pkgs, ... }:

{
  imports = [
    ../hyprland.nix
    ./tablette.nix
    ./embarque.nix
    ./services.nix
    ./applis.nix
    ./materiel.nix
    ./disque.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  system.stateVersion = "26.11";
  networking.hostName = "faith";
  boot.kernelPackages = pkgs.linuxPackages_latest;
  time.timeZone = "Europe/Paris";
  i18n.defaultLocale = "fr_FR.UTF-8";
  console.keyMap = "fr";
  services = {
    xserver.xkb.layout = "fr";
    displayManager = {
      defaultSession = "hyprland";
      sddm = {
        enable = true;
        wayland.enable = true;
      };
    };
  };
  users.users.priax = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = [
        pkgs.qt6Packages.fcitx5-chinese-addons
      ];
      settings.addons.wayland.globalSection."Allow Overriding System XKB Settings" = false;
      settings.inputMethod = {
        GroupOrder = {
          "0" = "Groupe 2";
          "1" = "Groupe 1";
        };
        "Groups/0" = {
          Name = "Groupe 2";
          "Default Layout" = "fr-oss";
          DefaultIM = "pinyin";
        };
        "Groups/0/Items/0".Name = "keyboard-fr-oss";
        "Groups/0/Items/1".Name = "pinyin";
        "Groups/1" = {
          Name = "Groupe 1";
          "Default Layout" = "us";
          DefaultIM = "keyboard-us";
        };
        "Groups/1/Items/0".Name = "keyboard-us";
      };
    };
  };
  nix = {
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    optimise.automatic = true;
  };
  virtualisation.vmVariant = {
    virtualisation = {
      memorySize = 4096;
      cores = 4;
      qemu.options = [
        "-device virtio-vga-gl"
        "-display gtk,gl=on,zoom-to-fit=on"
      ];
    };
    users.users.priax.initialPassword = "tempo";
  };
}
