{ pkgs, ... }:

{
  networking.networkmanager.enable = true;
  users.users.priax.extraGroups = [ "networkmanager" ];

  hardware = {
    bluetooth.enable = true;
    enableRedistributableFirmware = true;
    cpu.intel.updateMicrocode = true;
    flipperzero.enable = true;
    graphics.extraPackages = [ pkgs.intel-media-driver ];
  };

  services = {
    printing = {
      enable = true;
      drivers = [ pkgs.gutenprint ];
    };
    fprintd.enable = true;
    thermald.enable = true;
    pcscd.enable = true;
  };

  zramSwap.enable = true;
}
