{ pkgs, ... }:

{
  imports = [
    ./tablette.nix
    ./embarque.nix
    ./services.nix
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
    desktopManager.plasma6.enable = true;
    displayManager.sddm = {
      enable = true;
      wayland.enable = true;
    };
  };
  users.users.priax = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    initialPassword = "tempo";
  };
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = [
        pkgs.qt6Packages.fcitx5-chinese-addons
      ];
    };
  };
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  virtualisation.vmVariant.virtualisation = {
    memorySize = 4096;
    cores = 4;
  };
}
