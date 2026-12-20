{ config, pkgs, ... }:

let
  fonts = [
    "Daydream"
    "TexMaths-BB"
    "TexMaths-Cal"
    "TexMaths-Frak"
    "TexMaths-Rm"
    "TexMaths-Scr"
    "TexMaths-Symbols"
  ];
  fontDir = if pkgs.stdenv.hostPlatform.isDarwin then "Library/Fonts" else ".local/share/fonts";
  fontFiles = builtins.listToAttrs (
    builtins.map (f: {
      name = "${fontDir}/${f}.ttf";
      value = {
        source = ./home/.local/share/fonts/${f}.ttf;
      };
    }) fonts
  );
in
{
  home = {
    username = "priax";
    homeDirectory = "/home/priax";
    stateVersion = "26.11";
    packages = with pkgs; [
      nil
      nixfmt
      statix
      lazygit
      ripgrep
      fd
    ];
    file = {
      ".clang-format".source = ./home/.clang-format;
      ".gdbinit".source = ./home/.gdbinit;
    }
    // fontFiles;
  };
  xdg.configFile."git/ignore".source = ./home/.config/git/ignore;

  programs.home-manager.enable = true;
  targets.genericLinux.enable = true;
  fonts.fontconfig.enable = true;

  # Pour un fichier que le programme réécrit (lazy-lock.json) : lien direct vers le repo.
  # xdg.configFile."nvim".source = config.lib.file.mkOutOfStoreSymlink
  #   "${config.home.homeDirectory}/delivery/dotfiles/home/.config/nvim";
}
