{ lib, pkgs, ... }:

let
  touches = {
    south = [
      "leftctrl"
      "leftalt"
      "leftmeta"
      "k"
    ];
    "0" = [ "b" ];
    "1" = [ "e" ];
    "2" = [ "m" ];
    "3" = [ "leftshift" ];
    "4" = [ "leftctrl" ];
    "5" = [ "5" ];
    "6" = [
      "leftctrl"
      "s"
    ];
    "7" = [
      "leftctrl"
      "z"
    ];
    "8" = [ "space" ];
    "9" = [
      "leftctrl"
      "leftshift"
      "z"
    ];
  };
in
{
  programs = {
    hyprland.enable = true;
    thunar = {
      enable = true;
      plugins = [ pkgs.thunar-archive-plugin ];
    };
  };
  security = {
    pam.services.hyprlock = { };
    wrappers.telecommande = {
      source = lib.getExe pkgs.evsieve;
      owner = "root";
      group = "telecommande";
      setgid = true;
    };
  };
  hardware = {
    bluetooth.enable = true;
    uinput.enable = true;
  };
  services = {
    blueman.enable = true;
    gnome.gnome-keyring.enable = true;
    gvfs.enable = true;
    power-profiles-daemon.enable = true;
    tumbler.enable = true;
    udisks2.enable = true;
    upower = {
      enable = true;
      criticalPowerAction = "Suspend";
      allowRiskyCriticalPowerAction = true;
      percentageAction = 3;
    };
    udev.extraRules = ''
      SUBSYSTEM=="input", KERNEL=="event*", ATTRS{id/vendor}=="28bd", ATTRS{id/product}=="0202", ENV{ID_INPUT_TABLET_PAD}=="1", GROUP="telecommande", SYMLINK+="input/telecommande", TAG+="systemd", ENV{SYSTEMD_USER_WANTS}+="telecommande.service"
    '';
  };
  systemd.user.services.telecommande = {
    unitConfig = {
      ConditionEnvironment = "XDG_CURRENT_DESKTOP=Hyprland";
      ConditionPathExists = "/dev/input/telecommande";
    };
    serviceConfig.ExecStart = lib.concatStringsSep " " (
      [ "/run/wrappers/bin/telecommande --input /dev/input/telecommande grab persist=exit" ]
      ++ lib.mapAttrsToList (
        bouton: t: "--map btn:${bouton} ${lib.concatMapStringsSep " " (k: "key:${k}") t}"
      ) touches
      ++ [ "--output key rel name=telecommande" ]
    );
  };
  users = {
    groups.telecommande = { };
    users.priax.extraGroups = [ "uinput" ];
  };
}
