{
  modulesPath,
  pkgs,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/cd-dvd/iso-image.nix")
    ./hyprland.nix
    ./faith/tablette.nix
  ];
  nixpkgs.hostPlatform = "x86_64-linux";
  system.stateVersion = "26.11";
  boot.kernelPackages = pkgs.linuxPackages_latest;
  isoImage = {
    makeEfiBootable = true;
    makeUsbBootable = true;
    appendToMenuLabel = "";
    squashfsCompression = "zstd -Xcompression-level 6";
  };
  networking = {
    hostName = "cle-usb";
    networkmanager.enable = true;
  };
  hardware = {
    enableRedistributableFirmware = true;
    graphics.extraPackages = [ pkgs.intel-media-driver ];
  };
  time.timeZone = "Europe/Paris";
  i18n.defaultLocale = "fr_FR.UTF-8";
  console.keyMap = "fr";
  services = {
    xserver.xkb.layout = "fr";
    displayManager = {
      defaultSession = "hyprland";
      autoLogin = {
        enable = true;
        user = "priax";
      };
      sddm = {
        enable = true;
        wayland.enable = true;
      };
    };
  };
  programs = {
    firefox.enable = true;
    fish.enable = true;
  };
  environment.systemPackages = with pkgs; [
    btrfs-progs
    cryptsetup
    git
    gptfdisk
    kitty
    pciutils
    restic
    usbutils
  ];
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  security.sudo.wheelNeedsPassword = false;
  users.users.priax = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    initialPassword = "tempo";
  };
  home-manager.users.priax.imports = [
    ../home.nix
    ../nix/hyprland.nix
  ];
}
