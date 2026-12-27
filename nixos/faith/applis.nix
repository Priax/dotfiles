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

  services = {
    atd.enable = true;
    locate = {
      enable = true;
      package = pkgs.plocate;
    };
  };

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
        dbus
        expat
        fontconfig
        freetype
        icu
        libbsd
        libdrm
        libGL
        libice
        libpng
        libpulseaudio
        libsm
        libx11
        libxcb
        libxcursor
        libxext
        libxfixes
        libxi
        libxinerama
        libxkbcommon
        libxkbfile
        libxrandr
        libxrender
        libxtst
        nspr
        nss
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
