{ pkgs, ... }:

let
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
    fl
    sauvegarde
  ];
}
