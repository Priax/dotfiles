let
  sousVolume = nom: {
    device = "/dev/disk/by-label/faith";
    fsType = "btrfs";
    options = [
      "subvol=${nom}"
      "compress=zstd:1"
      "noatime"
    ];
  };
  fat = device: {
    inherit device;
    fsType = "vfat";
    options = [ "umask=0077" ];
  };
  luks = partuuid: {
    device = "/dev/disk/by-partuuid/${partuuid}";
    allowDiscards = true;
  };
in
{
  boot = {
    loader = {
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/efi";
      };
      systemd-boot = {
        enable = true;
        xbootldrMountPoint = "/boot";
        configurationLimit = 10;
      };
    };
    initrd = {
      availableKernelModules = [
        "nvme"
        "sd_mod"
        "usb_storage"
        "usbhid"
        "vmd"
        "xhci_pci"
      ];
      luks.devices = {
        faith-p7 = luks "c0f753a5-285c-4370-915a-30d4e450aca6";
        faith-p6 = luks "62d8941b-eb21-419c-bb40-f023d46c7a91";
      };
    };
    kernelModules = [ "kvm-intel" ];
  };
  services = {
    btrfs.autoScrub.enable = true;
    snapper = {
      persistentTimer = true;
      configs.home = {
        SUBVOLUME = "/home";
        ALLOW_USERS = [ "priax" ];
        TIMELINE_CREATE = true;
        TIMELINE_CLEANUP = true;
        TIMELINE_LIMIT_HOURLY = 24;
        TIMELINE_LIMIT_DAILY = 7;
        TIMELINE_LIMIT_MONTHLY = 0;
        TIMELINE_LIMIT_YEARLY = 0;
      };
    };
  };
  # snapper ne crée pas ce sous-volume lui-même
  systemd.tmpfiles.rules = [ "v /home/.snapshots 0755 root root -" ];
  fileSystems = {
    "/" = sousVolume "root";
    "/home" = sousVolume "home";
    "/nix" = sousVolume "nix";
    "/boot" = fat "/dev/disk/by-partuuid/f1b03e6c-44ba-4aab-9e71-f99a28b9ae31";
    # ESP partagée avec Windows
    "/efi" = fat "/dev/disk/by-uuid/8A5B-3807";
  };
}
