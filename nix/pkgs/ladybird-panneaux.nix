{
  lib,
  fetchFromGitHub,
  fetchurl,
  runCommand,
  rustPlatform,
  qt6,
  stdenvNoCC,
  ladybird,
  libva,
  libxcb-wm,
  libyuv,
  pipewire,
  wayland,
  wayland-scanner,
  officiel,
}:

let
  inherit (lib.importJSON ./ladybird.json) sources llvm panneaux;

  src = fetchFromGitHub {
    owner = "LadybirdBrowser";
    repo = "ladybird";
    tag = officiel.version;
    hash = sources;
  };

  corrigerMimalloc =
    paquet:
    if lib.getName paquet != "mimalloc" then
      paquet
    else
      paquet.overrideAttrs {
        prePatch = ''
          for f in ${src}/Meta/CMake/vcpkg/overlay-ports/mimalloc/*.diff; do
            patch -p1 < $f
          done
        '';
      };

  mathsLlvm =
    runCommand "llvm-libc"
      {
        src = fetchurl {
          url = "https://github.com/llvm/llvm-project/archive/${llvm.commit}.tar.gz";
          inherit (llvm) hash;
        };
      }
      ''
        mkdir $out
        tar -xzf $src -C $out --strip-components=1 llvm-project-${llvm.commit}/libc
        mv $out/libc $out/llvm-libc
      '';

  interface = ladybird.overrideAttrs (prev: {
    pname = "ladybird-interface";
    inherit (officiel) version;

    inherit src;
    outputs = [
      "out"
      "clangd"
    ];

    cargoDeps = rustPlatform.importCargoLock { lockFile = ./ladybird-cargo.lock; };

    patches = [
      (fetchurl {
        name = "panneaux.diff";
        url = "https://github.com/Priax/ladybird/compare/${panneaux.base}...${panneaux.commit}.diff";
        inherit (panneaux) hash;
      })
    ];

    postPatch = ''
      substituteInPlace Meta/CMake/rust_crate.cmake \
        --replace-fail 'RUSTC_TARGET_FLAGS -Dwarnings ' 'RUSTC_TARGET_FLAGS '
      substituteInPlace Meta/CMake/check_for_dependencies.cmake \
        --replace-fail libavcodec-ladybird libavcodec \
        --replace-fail libavutil-ladybird libavutil \
        --replace-fail libswresample-ladybird libswresample
      sed -Ei 's/find_package\(ICU [0-9.]+ EXACT/find_package(ICU/' Meta/CMake/check_for_dependencies.cmake
      substituteInPlace Meta/CMake/lagom_install_options.cmake \
        --replace-fail "\''${CMAKE_INSTALL_BINDIR}" bin \
        --replace-fail "\''${CMAKE_INSTALL_LIBDIR}" lib
      substituteInPlace CMakeLists.txt --replace-fail 'include(noto_emoji)' ""
      substituteInPlace UI/CMakeLists.txt \
        --replace-fail 'add_dependencies(ladybird ''${ladybird_helper_processes})' ""
    '';

    nativeBuildInputs = prev.nativeBuildInputs ++ [ wayland-scanner ];
    buildInputs = map corrigerMimalloc prev.buildInputs ++ [
      libva
      libxcb-wm
      libyuv
      pipewire
      wayland
    ];
    cmakeFlags = prev.cmakeFlags ++ [
      (lib.cmakeFeature "LLVM_LIBC_INCLUDE_DIR" "${mathsLlvm}")
      (lib.cmakeBool "LADYBIRD_CARGO_REPLAY" false)
    ];
    ninjaFlags = [ "ladybird" ];

    postBuild = ''
      ninja -t targets all | sed -nE 's/^([^/].*\.h): CUSTOM_COMMAND$/\1/p' | sort -u |
        xargs ninja -j$NIX_BUILD_CORES
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out/{bin,lib}
      cp bin/ladybird $out/bin/
      cp -P lib/lib*.so* $out/lib/
      for f in $out/bin/ladybird $(find $out/lib -type f); do
        chemins=$(patchelf --print-rpath $f | tr : '\n' | grep '^/nix/store' | paste -sd:)
        patchelf --set-rpath $out/lib:$chemins $f
      done
      mkdir -p $clangd/generes
      cp compile_commands.json $clangd/
      echo "$NIX_CFLAGS_COMPILE" > $clangd/nix-cflags
      find . -name '*.h' -print0 | xargs -0 cp --parents -t $clangd/generes
      runHook postInstall
    '';
    dontWrapQtApps = true;
  });
in
stdenvNoCC.mkDerivation {
  pname = "ladybird-panneaux";
  inherit (officiel) version;

  dontUnpack = true;
  nativeBuildInputs = [ qt6.wrapQtAppsHook ];
  buildInputs = [
    qt6.qtbase
    qt6.qtpositioning
    qt6.qtsvg
    qt6.qtwayland
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/{bin,share}
    cp ${interface}/bin/ladybird $out/bin/
    ln -s ${officiel}/libexec $out/libexec
    ln -s ${officiel}/share/* $out/share/
    rm $out/share/{applications,dbus-1}
    cp -r --no-preserve=mode ${officiel}/share/{applications,dbus-1} $out/share/
    substituteInPlace $out/share/applications/*.desktop $out/share/dbus-1/services/*.service \
      --replace-fail ${officiel} $out
    runHook postInstall
  '';

  passthru = { inherit interface; };

  meta = officiel.meta // {
    description = "Ladybird with tab panels";
    sourceProvenance = [
      lib.sourceTypes.fromSource
      lib.sourceTypes.binaryNativeCode
    ];
  };
}
