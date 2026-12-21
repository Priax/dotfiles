{
  lib,
  rustPlatform,
  fetchFromGitLab,
  pkg-config,
  llvmPackages,
  libbpf,
  elfutils,
  zlib,
  systemdLibs,
}:

rustPlatform.buildRustPackage rec {
  pname = "udev-hid-bpf";
  version = "2.3.0-20260703";

  src = fetchFromGitLab {
    domain = "gitlab.freedesktop.org";
    owner = "libevdev";
    repo = "udev-hid-bpf";
    tag = version;
    hash = "sha256-MfAiOCOE2UeS0MGyWgwJ2GW3qO2fo6TPrB9W1MT0NWQ=";
  };

  cargoLock.lockFile = "${src}/Cargo.lock";

  env = {
    MESON_BUILD = "1";
    MESON_BINDIR = "${placeholder "out"}/bin";
    BPF_LOOKUP_DIRS = "/run/current-system/sw/lib/firmware/hid/bpf";
    LIBBPF_SYS_LIBRARY_PATH = "${libbpf}/lib";
  };

  # clang non enveloppé pour compiler attach.bpf.c vers la cible bpf
  nativeBuildInputs = [
    pkg-config
    llvmPackages.clang-unwrapped
    rustPlatform.bindgenHook
  ];

  buildInputs = [
    libbpf
    elfutils
    zlib
    systemdLibs
  ];

  doCheck = false;

  meta = {
    description = "Loader for HID-BPF programs, run from udev";
    homepage = "https://gitlab.freedesktop.org/libevdev/udev-hid-bpf";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
    mainProgram = "udev-hid-bpf";
  };
}
