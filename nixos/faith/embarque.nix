{ pkgs, ... }:

{
  services.udev.packages = [ pkgs.openocd ];
  users.users.priax.extraGroups = [ "dialout" ];
}
