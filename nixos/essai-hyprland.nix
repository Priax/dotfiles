{ pkgs, modulesPath, ... }:

{
  imports = [ (modulesPath + "/virtualisation/qemu-vm.nix") ];
  nixpkgs.hostPlatform = "x86_64-linux";
  system.stateVersion = "26.11";
  networking.hostName = "essai";
  console.keyMap = "fr";
  services = {
    xserver.xkb.layout = "fr";
    displayManager.sddm = {
      enable = true;
      wayland.enable = true;
    };
  };
  programs.hyprland.enable = true;
  environment.systemPackages = [ pkgs.kitty ];
  users.users.priax = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    initialPassword = "tempo";
  };
  virtualisation = {
    memorySize = 4096;
    cores = 4;
    qemu.options = [
      "-device virtio-vga-gl"
      "-display gtk,gl=on,zoom-to-fit=on"
    ];
  };
}
