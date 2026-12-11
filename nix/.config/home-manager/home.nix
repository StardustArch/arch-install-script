{ config, pkgs, lib, username, ... }:

{
  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "25.11"; # Não alterar sem ler as release notes.

  imports = [
    ./modules/packages.nix
    ./modules/git.nix
    ./modules/editor.nix
    ./modules/shell.nix
  ];

  nixpkgs.config.allowUnfree = true;
  fonts.fontconfig.enable = true;

  # ============================================================
  # PROGRAMAS
  # ============================================================
  programs.home-manager.enable = true;
}
