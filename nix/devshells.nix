{ pkgs, zephyr }:

{
  haskell = pkgs.mkShell {
    packages = with pkgs; [
      ghc
      cabal-install
      haskellPackages.cabal-fmt
      stack
      haskell-language-server
    ];
  };

  puyorust = pkgs.mkShell rec {
    nativeBuildInputs = [ pkgs.pkg-config ];
    buildInputs = with pkgs; [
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
    LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath buildInputs;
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
