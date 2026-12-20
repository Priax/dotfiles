{ config, pkgs, ... }:

{
  home.username = "priax";
  home.homeDirectory = "/home/priax";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;
  targets.genericLinux.enable = true;

  home.file.".clang-format".source = ./home/.clang-format;

  # Pour un fichier que le programme réécrit (lazy-lock.json) : lien direct vers le repo.
  # xdg.configFile."nvim".source = config.lib.file.mkOutOfStoreSymlink
  #   "${config.home.homeDirectory}/delivery/dotfiles/home/.config/nvim";
}
