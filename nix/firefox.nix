{
  lib,
  pkgs,
  dotfiles,
  ...
}:

let
  profilsParDefaut = pkgs.writeText "profils-par-defaut.awk" ''
    /^\[/                   { install = /^\[Install/; path = "" }
    /^Path=/                { path = substr($0, 6) }
    install && /^Default=/  { print substr($0, 9) }
    !install && /^Default=1$/ { print path }
  '';
in
{
  home.activation.firefoxStyle = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    for root in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox"; do
      [[ -f $root/profiles.ini ]] || continue
      while IFS= read -r profil; do
        [[ $profil == /* ]] || profil="$root/$profil"
        [[ -d $profil ]] || continue
        for f in chrome user.js; do
          if [[ -e $profil/$f && ! -L $profil/$f ]]; then
            warnEcho "Firefox: $profil/$f existe déjà, laissé en place"
          else
            run ln -sfn "${dotfiles}/firefox/$f" "$profil/$f"
          fi
        done
      done < <(${pkgs.gawk}/bin/awk -f ${profilsParDefaut} "$root/profiles.ini")
    done
  '';
}
