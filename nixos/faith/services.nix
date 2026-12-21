{ lib, pkgs, ... }:

{
  virtualisation = {
    docker = {
      enable = true;
      daemon.settings = {
        dns = [
          "10.64.0.1"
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
    "docker"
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
