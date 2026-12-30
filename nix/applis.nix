{ pkgs, ladybird-panneaux, ... }:

{
  home.packages = with pkgs; [
    discord
    filezilla
    fontforge-gtk
    gimp
    godot
    kdePackages.kdenlive
    krita
    ladybird-panneaux
    libreoffice-qt
    localsend
    mediawriter
    (mpv.override { scripts = [ mpvScripts.mpris ]; })
    olympus
    osu-lazer-bin
    pdfpc
    qbittorrent
    retroarch
    scrcpy
    swayimg
    tor-browser
    vesktop
    vlc
  ];

  xdg.configFile."Ladybird/NativeMessagingHosts/org.kde.plasma.browser_integration.json".source =
    "${pkgs.kdePackages.plasma-browser-integration}/lib/mozilla/native-messaging-hosts/org.kde.plasma.browser_integration.json";
}
