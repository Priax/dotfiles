{ pkgs, ladybird-panneaux, ... }:

{
  home.packages = with pkgs; [
    discord
    filezilla
    fontforge-gtk
    gimp
    godot
    hunspellDicts.en_GB-ise
    hunspellDicts.en_US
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
    (runCommand "hunspell-fr_FR" { } ''
      mkdir -p $out/share/hunspell
      for ext in aff dic; do
        ln -s ${hunspellDicts.fr-any}/share/hunspell/fr-toutesvariantes.$ext $out/share/hunspell/fr_FR.$ext
      done
    '')
    scrcpy
    swayimg
    tor-browser
    vesktop
    vlc
  ];

  xdg.configFile."Ladybird/NativeMessagingHosts/org.kde.plasma.browser_integration.json".source =
    "${pkgs.kdePackages.plasma-browser-integration}/lib/mozilla/native-messaging-hosts/org.kde.plasma.browser_integration.json";
}
