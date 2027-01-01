{ lib, pkgs, ... }:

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

  rappel = pkgs.writeShellApplication {
    name = "rappel-sauvegarde";
    runtimeInputs = with pkgs; [
      findutils
      libnotify
    ];
    text = ''
      if [[ -z $(find "$HOME/.local/state/sauvegarde" -mtime -14 2>/dev/null) ]]; then
          notify-send -a sauvegarde "Sauvegarde" "Rien depuis 14 jours: brancher le disque et lancer sauvegarde"
      fi
    '';
  };
in
{
  home.packages = [
    fl
    sauvegarde
  ];

  systemd.user = {
    services.rappel-sauvegarde = {
      Unit.Description = "Rappelle de faire une sauvegarde";
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe rappel;
      };
    };
    timers.rappel-sauvegarde = {
      Unit.Description = "Rappelle de faire une sauvegarde";
      Timer = {
        OnCalendar = "18:00";
        Persistent = true;
      };
      # avant la session graphique mako ne peut pas afficher le rappel
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
