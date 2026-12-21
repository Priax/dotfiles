{ lib, ... }:

{
  xdg.configFile."autostart/org.kde.kalendarac.desktop".source =
    ../home/.config/autostart/org.kde.kalendarac.desktop;
  xdg.configFile."pipewire/pipewire.conf.d/60-echo-cancel.conf".source =
    ../home/.config/pipewire/pipewire.conf.d/60-echo-cancel.conf;

  home.activation.kdeTerminal = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for kw in /usr/bin/kwriteconfig6 /run/current-system/sw/bin/kwriteconfig6; do
      if [[ -x $kw ]]; then
        run "$kw" --file kdeglobals --group General --key TerminalApplication kitty
        run "$kw" --file kdeglobals --group General --key TerminalService kitty.desktop
        break
      fi
    done
  '';
}
