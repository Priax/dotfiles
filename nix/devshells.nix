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
