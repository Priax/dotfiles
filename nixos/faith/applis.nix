{ options, pkgs, ... }:

{
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "kitty.desktop" ];
  };

  services = {
    atd.enable = true;
    locate = {
      enable = true;
      package = pkgs.plocate;
      prunePaths = options.services.locate.prunePaths.default ++ [ "/home/.snapshots" ];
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
    direnv = {
      enable = true;
      direnvrcExtra = ''
        direnv_layout_dir() {
          echo "''${XDG_CACHE_HOME:-$HOME/.cache}/direnv/layouts/$(printf %s "$PWD" | sha1sum | cut -c1-12)-''${PWD##*/}"
        }
      '';
    };
    firefox.enable = true;
    fish.enable = true;
    gnupg.agent.enable = true;
    kdeconnect.enable = true;
    partition-manager.enable = true;
  };
  users.users.priax.shell = pkgs.fish;
}
