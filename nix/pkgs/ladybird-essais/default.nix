{
  lib,
  stdenv,
  dbus,
  libxkbcommon,
  makeWrapper,
  python3,
  sway,
  wayland,
  wayland-scanner,
  wtype,
}:

stdenv.mkDerivation {
  pname = "ladybird-essais";
  version = "1";
  src = ./.;

  nativeBuildInputs = [
    makeWrapper
    wayland-scanner
  ];
  buildInputs = [
    libxkbcommon
    python3
    wayland
  ];

  buildPhase = ''
    runHook preBuild
    protocole=virtual-keyboard.xml
    cp ${wtype.src}/protocol/virtual-keyboard-unstable-v1.xml $protocole
    wayland-scanner client-header $protocole virtual-keyboard.h
    wayland-scanner private-code $protocole virtual-keyboard.c
    $CC -O1 -I. clavier.c virtual-keyboard.c -o clavier -lwayland-client -lxkbcommon
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -D clavier $out/libexec/clavier
    install -D essais.py $out/bin/ladybird-essais
    patchShebangs $out/bin
    wrapProgram $out/bin/ladybird-essais --prefix PATH : $out/libexec:${
      lib.makeBinPath [
        dbus
        sway
      ]
    }
    runHook postInstall
  '';

  meta.mainProgram = "ladybird-essais";
}
