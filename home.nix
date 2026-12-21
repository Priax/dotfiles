{ config, dotfiles, ... }:

let
  dot = "${dotfiles}/home";
in
{
  imports = [
    ./nix/fonts.nix
    ./nix/packages.nix
    ./nix/nix.nix
    ./nix/git.nix
    ./nix/ssh.nix
    ./nix/shell.nix
  ];

  home = {
    stateVersion = "26.11";
    file = {
      ".clang-format".source = ./home/.clang-format;
      ".gdbinit".source = ./home/.gdbinit;
    };
  };

  programs.home-manager.enable = true;

  xdg.configFile = {
    "git/ignore".source = ./home/.config/git/ignore;
    "nvim".source = config.lib.file.mkOutOfStoreSymlink "${dot}/.config/nvim";
    "kitty".source = config.lib.file.mkOutOfStoreSymlink "${dot}/.config/kitty";
    "fish".source = config.lib.file.mkOutOfStoreSymlink "${dot}/.config/fish";
  };
}
