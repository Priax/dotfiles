{ lib, pkgs, ... }:

{
  virtualisation = {
    docker.rootless = {
      enable = true;
      setSocketVariable = true;
      daemon.settings = {
        dns = [
          "8.8.8.8"
          "8.8.4.4"
        ];
      };
    };
    virtualbox.host.enable = true;
  };
  services = {
    postgresql.enable = true;
    mysql = {
      enable = true;
      package = pkgs.mariadb_118;
    };
    ollama.enable = true;
  };
  systemd.services = {
    mysql = {
      wantedBy = lib.mkForce [ ];
      aliases = [ "mariadb.service" ];
    };
    ollama.wantedBy = lib.mkForce [ ];
  };
  programs = {
    steam.enable = true;
    wireshark = {
      enable = true;
      package = pkgs.wireshark;
    };
  };
  security = {
    rtkit.enable = true;
    pam.loginLimits = [
      {
        domain = "@audio";
        type = "-";
        item = "rtprio";
        value = "70";
      }
      {
        domain = "@audio";
        type = "-";
        item = "memlock";
        value = "4194304";
      }
    ];
  };
  users.users.priax.extraGroups = [
    "audio"
    "wireshark"
    "vboxusers"
  ];
  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "ngrok"
      "discord"
      "discord-unwrapped"
      "steam"
      "steam-unwrapped"
    ];
}
