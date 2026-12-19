{ config, pkgs, lib, ... }:

{
  # Pacotes CLI e essenciais do utilizador (fonte Nerd vem do pacman;
  # power-menu removido: usava rofi + hyprlock, substituídos pelo Noctalia).
  #
  # Nota: dconf e gsettings-desktop-schemas saíram daqui porque estão no
  # pacman oficial (confirmado com pacman -Q). glib ficou porque não existe
  # no pacman oficial (só no AUR, versão antiga 1.2.10).
  home.packages = (with pkgs; [
    eza bat ripgrep fzf fd jq tldr fastfetch lazygit gh
    grim slurp swappy wl-clipboard
    glib
  ]);
}
