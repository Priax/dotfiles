{ pkgs, ... }:

{
  home.packages = with pkgs; [
    nil
    nixfmt
    statix
    lazygit
    ripgrep
    fd
    shellcheck
  ];
}
