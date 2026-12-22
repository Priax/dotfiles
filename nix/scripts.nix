{ pkgs, ... }:

let
  krita-bureau = pkgs.writeShellApplication {
    name = "krita-bureau";
    text = builtins.readFile ../home/.local/bin/krita-bureau;
  };

  fl = pkgs.writeShellApplication {
    name = "fl";
    text = builtins.readFile ../home/.local/bin/fl;
    bashOptions = [
      "nounset"
      "pipefail"
    ];
  };

  sauvegarde = pkgs.writeShellApplication {
    name = "sauvegarde";
    runtimeInputs = [ pkgs.restic ];
    text = builtins.readFile ../home/.local/bin/sauvegarde;
  };
in
{
  home.packages = [
    krita-bureau
    fl
    sauvegarde
  ];
  xdg.dataFile."applications/net.local.krita-bureau.desktop".source =
    ../home/.local/share/applications/net.local.krita-bureau.desktop;
}
