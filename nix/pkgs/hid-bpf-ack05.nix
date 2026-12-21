{
  stdenvNoCC,
  llvmPackages,
  bpftools,
  linuxHeaders,
  kernel,
}:

stdenvNoCC.mkDerivation {
  pname = "hid-bpf-ack05";
  inherit (kernel) version;

  src = ../../home/src/hid-bpf-ack05;

  nativeBuildInputs = [
    llvmPackages.clang-unwrapped
    llvmPackages.llvm
    bpftools
  ];

  buildPhase = ''
    runHook preBuild
    bpftool btf dump file ${kernel.dev}/vmlinux format c > include/vmlinux.h
    clang -g -O2 --target=bpf -Wall -Werror -Wno-microsoft-anon-tag -fms-extensions \
      -Iinclude -Ikernel -I${linuxHeaders}/include -c 0010-XPPen__ACK05.bpf.c -o 0010-XPPen__ACK05.bpf.o
    llvm-strip -g 0010-XPPen__ACK05.bpf.o
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm644 0010-XPPen__ACK05.bpf.o $out/lib/hid-bpf/0010-XPPen__ACK05.bpf.o
    runHook postInstall
  '';
}
