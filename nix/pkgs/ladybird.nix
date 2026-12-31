{
  lib,
  stdenv,
  fetchurl,
  rpmextract,
  autoPatchelfHook,
  dbus,
  ffmpeg,
  glib,
  libdrm,
  libgbm,
  libglvnd,
  libpulseaudio,
  libva,
  libxcb,
  libxcb-wm,
  libxscrnsaver,
  pipewire,
  qt6,
  vulkan-loader,
  wayland,
}:

let
  # Écrit par lib/update-ladybird.py, que lance « dot upgrade »
  latest = lib.importJSON ./ladybird.json;
in
stdenv.mkDerivation {
  pname = "ladybird";
  inherit (latest) version;

  src = fetchurl { inherit (latest) url hash; };

  nativeBuildInputs = [
    rpmextract
    autoPatchelfHook
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    dbus
    glib
    libdrm
    libglvnd
    libpulseaudio
    libxcb
    libxcb-wm
    libxscrnsaver
    pipewire
    qt6.qtbase
    qt6.qtpositioning
    qt6.qtsvg
    stdenv.cc.cc
    vulkan-loader
    wayland
  ];

  unpackPhase = "rpmextract $src";

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r opt/ladybird/. $out/
    cp -r usr/share/{applications,dbus-1,icons,metainfo} $out/share/
    substituteInPlace $out/share/applications/*.desktop $out/share/dbus-1/services/*.service \
      --replace-fail /opt/ladybird $out
    runHook postInstall
  '';

  runtimeDependencies = map lib.getLib [
    ffmpeg
    libgbm
    libglvnd
    libva
  ];

  # La sandbox n'autorise que les chemins FHS: ce manifeste lui ajoute les pilotes du store
  preFixup = ''
    mkdir -p $out/share/sandbox
    echo '{"layer":{"library_path":"/nix/store"}}' > $out/share/sandbox/store.json
    qtWrapperArgs+=(--set VK_ADD_LAYER_PATH $out/share/sandbox)
  '';

  # Facultatives, pour les manettes
  autoPatchelfIgnoreMissingDeps = [
    "libGLES_CM.so.1"
    "libsteam_api.so"
  ];
  # strip rend libicudata inutilisable
  dontStrip = true;

  meta = {
    description = "Independent web browser with its own engine";
    homepage = "https://ladybird.org";
    license = lib.licenses.bsd2;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "ladybird";
  };
}
