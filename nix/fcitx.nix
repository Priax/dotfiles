{ config, lib, ... }:

let
  fedora = config.targets.genericLinux.enable;
  desktopFile =
    if fedora then
      "/usr/share/applications/org.fcitx.Fcitx5.desktop"
    else
      "/run/current-system/sw/share/applications/org.fcitx.Fcitx5.desktop";
in
{
  home.activation.fcitx5InputMethod = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for kw in /usr/bin/kwriteconfig6 /run/current-system/sw/bin/kwriteconfig6; do
      if [[ -x $kw ]]; then
        run "$kw" --file kwinrc --group Wayland --key InputMethod ${desktopFile}
        break
      fi
    done
  '';

  xdg.configFile."autostart/imsettings-start.desktop" = lib.mkIf fedora {
    text = ''
      [Desktop Entry]
      Hidden=true
    '';
  };
}
