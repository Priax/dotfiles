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
in
{
  home.packages = [
    krita-bureau
    fl
  ];
  xdg.dataFile."applications/net.local.krita-bureau.desktop".source =
    ../home/.local/share/applications/net.local.krita-bureau.desktop;
}
