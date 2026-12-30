{ pkgs, ... }:

{
  networking.networkmanager.enable = true;
  users.users.priax.extraGroups = [ "networkmanager" ];

  hardware = {
    bluetooth = {
      enable = true;
      package = pkgs.bluez.overrideAttrs (old: {
        patches = old.patches ++ [
          (pkgs.fetchpatch2 {
            url = "https://git.kernel.org/pub/scm/bluetooth/bluez.git/patch/?id=b7d71e5067856b0daf2f1f73b3fc95483236610e";
            hash = "sha256-0+YmgVASf+aExTZ/AAvJOEUXNx03ks6n9qRiHX3CCXE=";
          })
        ];
      });
    };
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
