{ pkgs, ... }:

{
  environment.systemPackages =
    with pkgs;
    [
      discord
      eog
      filezilla
      fontforge-gtk
      gimp
      godot
      kitty
      krita
      (callPackage ../../nix/pkgs/ladybird.nix { })
      libreoffice-qt
      mediawriter
      mpv
      pdfpc
      qFlipper
      retroarch
      perf
      pgadmin4-desktopmode
      qbittorrent
      vesktop
      vlc
    ]
    ++ (with kdePackages; [
      colord-kde
      kcalc
      kdenetwork-filesharing
      kdenlive
      kdialog
      kio-gdrive
      ksshaskpass
      plasma-disks
      plasma-vault
    ]);

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    konsole
    kate
    elisa
    discover
    khelpcenter
    krdp
  ];

  networking.networkmanager.enable = true;
  users.users.priax.extraGroups = [ "networkmanager" ];

  hardware = {
    bluetooth.enable = true;
    enableRedistributableFirmware = true;
    cpu.intel.updateMicrocode = true;
    graphics.extraPackages = [ pkgs.intel-media-driver ];
  };

  services = {
    printing = {
      enable = true;
      drivers = [ pkgs.gutenprint ];
    };
    fprintd.enable = true;
    thermald.enable = true;
    pcscd.enable = true;
    atd.enable = true;
    locate = {
      enable = true;
      package = pkgs.plocate;
    };
  };

  hardware.flipperzero.enable = true;
  zramSwap.enable = true;

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
  ];

  programs = {
    nix-ld.enable = true;
    firefox.enable = true;
    fish.enable = true;
    gnupg.agent.enable = true;
    kdeconnect.enable = true;
    partition-manager.enable = true;
  };
  users.users.priax.shell = pkgs.fish;
}
