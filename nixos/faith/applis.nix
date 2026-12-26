{
  pkgs,
  ladybird-panneaux,
  ...
}:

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
      ladybird-panneaux
      libreoffice-qt
      localsend
      mediawriter
      (mpv.override { scripts = [ mpvScripts.mpris ]; })
      olympus
      pdfpc
      qFlipper
      retroarch
      perf
      qbittorrent
      vesktop
      vlc
    ]
    ++ (with kdePackages; [
      kdenlive
    ]);

  home-manager.users.priax.xdg.configFile."Ladybird/NativeMessagingHosts/org.kde.plasma.browser_integration.json".source =
    "${pkgs.kdePackages.plasma-browser-integration}/lib/mozilla/native-messaging-hosts/org.kde.plasma.browser_integration.json";

  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "kitty.desktop" ];
  };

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
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        alsa-lib
        fontconfig
        freetype
        icu
        libGL
        libpulseaudio
        libx11
        libxcb
        libxcursor
        libxext
        libxfixes
        libxi
        libxinerama
        libxkbcommon
        libxrandr
        libxrender
        libxtst
        pipewire
        vulkan-loader
        wayland
      ];
    };
    firefox.enable = true;
    fish.enable = true;
    gnupg.agent.enable = true;
    kdeconnect.enable = true;
    partition-manager.enable = true;
  };
  users.users.priax.shell = pkgs.fish;
}
