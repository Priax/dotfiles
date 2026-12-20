{ pkgs, ... }:

let
  fonts = [
    "Daydream"
    "TexMaths-BB"
    "TexMaths-Cal"
    "TexMaths-Frak"
    "TexMaths-Rm"
    "TexMaths-Scr"
    "TexMaths-Symbols"
  ];
  fontDir = if pkgs.stdenv.hostPlatform.isDarwin then "Library/Fonts" else ".local/share/fonts";
  fontFiles = builtins.listToAttrs (
    builtins.map (f: {
      name = "${fontDir}/${f}.ttf";
      value = {
        source = ../home/.local/share/fonts/${f}.ttf;
      };
    }) fonts
  );
in
{
  home.file = fontFiles;
  fonts.fontconfig.enable = true;
}
