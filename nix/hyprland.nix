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
    bibata-cursors
    blueman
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
  xdg.configFile =
    lib.genAttrs
      [
        "fuzzel"
        "hypr"
        "mako"
        "matugen"
        "quickshell"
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
        text/markdown=kitty-open.desktop
      '';
    };
}
