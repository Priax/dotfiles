{ lib, ... }:

{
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
