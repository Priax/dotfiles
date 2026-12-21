{ lib, pkgs, ... }:

let
  python = pkgs.python3.withPackages (ps: [ ps.openpyxl ]);
  attendreReseau = pkgs.writeShellScript "attendre-reseau" ''
    for _ in $(${pkgs.coreutils}/bin/seq 30); do
      ${pkgs.getent}/bin/getent hosts ag.wd3.myworkdayjobs.com >/dev/null && exit 0
      ${pkgs.coreutils}/bin/sleep 10
    done
    exit 0
  '';
in
{
  systemd.user.services.veille-stages = {
    Unit.Description = "Veille des offres de stage (Airbus, Thales, Alten, Scalian, Capgemini, CEA)";
    Service = {
      Type = "oneshot";
      ExecStartPre = "${attendreReseau}";
      ExecStart = "${python}/bin/python3 %h/src/veille-stages/veille.py";
      Environment = "PATH=${lib.makeBinPath [ pkgs.libnotify ]}";
    };
  };

  systemd.user.timers.veille-stages = {
    Unit.Description = "Lance la veille des offres de stage chaque matin";
    Timer = {
      OnCalendar = "*-*-* 09:00";
      Persistent = true;
      RandomizedDelaySec = "10min";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
