{ config, ... }:

{
  imports = [
    ./nix/fonts.nix
    ./nix/packages.nix
    ./nix/nix.nix
  ];

  home = {
    stateVersion = "26.11";
    file = {
      ".clang-format".source = ./home/.clang-format;
      ".gdbinit".source = ./home/.gdbinit;
    };
  };
  xdg.configFile."git/ignore".source = ./home/.config/git/ignore;

  programs.home-manager.enable = true;

  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/delivery/dotfiles/home/.config/nvim";
}
