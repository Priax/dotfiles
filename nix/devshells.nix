{ pkgs, zephyr }:

let
  noyau = pkgs.linuxPackages_latest.kernel;
  graphique = with pkgs; [
    alsa-lib
    libGL
    libx11
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    udev
    vulkan-loader
    wayland
  ];
  graphiqueAero =
    graphique
    ++ (with pkgs; [
      at-spi2-core
      fontconfig
      libxtst
    ]);
in
{
  aero = pkgs.mkShell {
    nativeBuildInputs = with pkgs; [
      gobject-introspection
      pkg-config
      (python3.withPackages (ps: [ ps.pygobject3 ]))
      wasm-bindgen-cli_0_2_130
    ];
    buildInputs = graphiqueAero;
    LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath graphiqueAero;
  };

  c = pkgs.mkShell {
    nativeBuildInputs = with pkgs; [
      cmake
      pkg-config
    ];
    buildInputs = with pkgs; [
      criterion
      ffmpeg
      glfw
      glm
      libconfig
      libpng
      libuuid
      ncurses
      openssl
      SDL2
      sfml_2
      zlib
    ];
  };

  fast-filament = pkgs.mkShellNoCC {
    packages = [ pkgs.poppler-utils ];
    PLAYWRIGHT_BROWSERS_PATH = pkgs.playwright-driver.browsers.override {
      withFirefox = false;
      withWebkit = false;
    };
  };

  haskell = pkgs.mkShell {
    packages = with pkgs; [
      ghc
      cabal-install
      haskellPackages.cabal-fmt
      stack
      haskell-language-server
    ];
  };

  noyau = pkgs.mkShell {
    nativeBuildInputs =
      noyau.moduleBuildDependencies
      ++ (with pkgs; [
        bison
        cpio
        flex
        ncurses
        ocaml-ng.ocamlPackages_4_14.findlib
        ocaml-ng.ocamlPackages_4_14.ocaml
        openssl
        pkg-config
        (sparse.override { llvm = null; })
        (runCommand "busybox-seul" { } ''
          mkdir -p $out/bin
          ln -s ${pkgsStatic.busybox}/bin/busybox $out/bin/
        '')
      ]);
    hardeningDisable = [ "all" ];
    KDIR = "${noyau.dev}/lib/modules/${noyau.modDirVersion}/build";
    KSRC = "${noyau.dev}/lib/modules/${noyau.modDirVersion}/source";
    KIMAGE = "${noyau}/bzImage";
  };

  puyorust = pkgs.mkShell {
    nativeBuildInputs = [ pkgs.pkg-config ];
    buildInputs = graphique;
    LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath graphique;
  };

  web = pkgs.mkShellNoCC {
    packages = with pkgs; [
      mariadb
      nest-cli
      nginx
      pm2
      sqlx-cli
      valkey
      wrangler
    ];
  };

  zephyr = pkgs.mkShell {
    packages = [
      (zephyr.sdk.override { targets = [ "arm-zephyr-eabi" ]; })
      zephyr.pythonEnv
      zephyr.hosttools-nix
      pkgs.cmake
      pkgs.ninja
    ];
    shellHook = ''
      export ZEPHYR_BASE=$HOME/zephyrproject/zephyr
    '';
  };
}
