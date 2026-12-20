{ pkgs, lib, ... }:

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
  localFonts = pkgs.runCommand "local-fonts" { } ''
    mkdir -p $out/share/fonts/truetype
    ${lib.concatMapStringsSep "\n" (
      f: "cp ${../home/.local/share/fonts/${f}.ttf} $out/share/fonts/truetype/${f}.ttf"
    ) fonts}
  '';
in
{
  home.packages = [ localFonts ];
  fonts.fontconfig.enable = true;
}
