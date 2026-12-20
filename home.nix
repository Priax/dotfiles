{ config, ... }:

{
  imports = [
    ./nix/fonts.nix
    ./nix/packages.nix
    ./nix/scripts.nix
  ];

  home = {
    username = "priax";
    homeDirectory = "/home/priax";
    stateVersion = "26.11";
    file = {
      ".clang-format".source = ./home/.clang-format;
      ".gdbinit".source = ./home/.gdbinit;
    };
  };
  xdg.configFile."git/ignore".source = ./home/.config/git/ignore;

  programs.home-manager.enable = true;
  targets.genericLinux.enable = true;

  # Pour un fichier que le programme réécrit (lazy-lock.json) : lien direct vers le repo.
  # xdg.configFile."nvim".source = config.lib.file.mkOutOfStoreSymlink
  #   "${config.home.homeDirectory}/delivery/dotfiles/home/.config/nvim";
}
