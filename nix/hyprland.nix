{
  config,
  dotfiles,
  lib,
  pkgs,
  ...
}:

let
  quickshell = pkgs.symlinkJoin {
    name = "quickshell-webp";
    paths = [ pkgs.quickshell ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/qs --prefix QT_PLUGIN_PATH : ${pkgs.kdePackages.qtimageformats}/${pkgs.kdePackages.qtbase.qtPluginPrefix}
    '';
  };
in
{
  home.packages = with pkgs; [
    adwaita-icon-theme
    brightnessctl
    cliphist
    file-roller
    fuzzel
    grim
    hypridle
    hyprlock
    hyprpaper
    hyprpicker
    hyprpolkitagent
    hyprsunset
    kitty
    (lib.lowPrio ffmpeg-headless)
    libnotify
    mako
    matugen
    mpvpaper
    nerd-fonts.jetbrains-mono
    pavucontrol
    playerctl
    quickshell
    satty
    slurp
    (tesseract.override {
      enableLanguages = [
        "chi_sim"
        "eng"
        "fra"
      ];
    })
    udiskie
    waybar
    wf-recorder
    wl-clipboard
    zathura
    zbar
    zenity
  ];
  fonts.fontconfig.enable = true;
  gtk = {
    enable = true;
    colorScheme = "dark";
    font = {
      name = "Noto Sans";
      size = 10;
    };
    theme = {
      name = "Orchis-Dark";
      package = pkgs.orchis-theme.override { tweaks = [ "black" ]; };
    };
    gtk4.theme = config.gtk.theme;
    iconTheme = {
      name = "Tela-circle-dark";
      package = pkgs.tela-circle-icon-theme;
    };
    cursorTheme = {
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
      size = 24;
    };
  };
  qt = {
    enable = true;
    platformTheme.name = "gtk3";
  };
  xdg.systemDirs.data = [ "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}" ];
  xdg.configFile =
    lib.genAttrs
      [
        "Thunar"
        "fuzzel"
        "hypr"
        "mako"
        "matugen"
        "quickshell"
        "swayimg"
        "udiskie"
        "waybar"
      ]
      (nom: {
        source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/${nom}";
      })
    // {
      "hyprland-mimeapps.list".text = ''
        [Default Applications]
        application/pdf=org.pwmt.zathura.desktop
        inode/directory=thunar.desktop
        text/markdown=kitty-open.desktop
        application/xml=org.neovim.nvim.desktop
        text/xml=org.neovim.nvim.desktop
        x-scheme-handler/http=org.ladybird.Ladybird.desktop
        x-scheme-handler/https=org.ladybird.Ladybird.desktop
        text/html=org.ladybird.Ladybird.desktop
        application/xhtml+xml=org.ladybird.Ladybird.desktop
        image/avif=swayimg.desktop
        image/bmp=swayimg.desktop
        image/gif=swayimg.desktop
        image/jpeg=swayimg.desktop
        image/jxl=swayimg.desktop
        image/png=swayimg.desktop
        image/svg+xml=swayimg.desktop
        image/tiff=swayimg.desktop
        image/webp=swayimg.desktop
      '';
    };
}
