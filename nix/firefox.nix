{ config, ... }:

let
  repo = "${config.home.homeDirectory}/delivery/dotfiles/firefox";
  profil = ".mozilla/firefox/6mjqrltg.default-release";
in
{
  home.file = {
    "${profil}/chrome".source = config.lib.file.mkOutOfStoreSymlink "${repo}/chrome";
    "${profil}/user.js".source = config.lib.file.mkOutOfStoreSymlink "${repo}/user.js";
  };
}
