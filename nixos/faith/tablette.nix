{ config, pkgs, ... }:

let
  loader = pkgs.callPackage ../../nix/pkgs/udev-hid-bpf.nix { };
  fix = pkgs.callPackage ../../nix/pkgs/hid-bpf-ack05.nix {
    inherit (config.boot.kernelPackages) kernel;
  };
  modalias = "hid:b0003g0001v000028BDp00000202";
in
{
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="hid", ENV{MODALIAS}=="${modalias}", RUN{program}+="${loader}/bin/udev-hid-bpf add $sys$devpath ${fix}/lib/hid-bpf/0010-XPPen__ACK05.bpf.o"
    ACTION=="remove", SUBSYSTEM=="hid", ENV{MODALIAS}=="${modalias}", RUN{program}+="${loader}/bin/udev-hid-bpf remove $sys$devpath"
  '';
}
