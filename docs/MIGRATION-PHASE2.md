# MIGRATION-PHASE2.md — Sequencia manual de migracao (Home Manager -> pacman + Stow)

Esta e a sequencia EXATA para correr à mao, nesta ordem. Ter um TTY aberto
(Ctrl+Alt+F3) durante TODO o processo.

Requisitos: o Home Manager ainda esta ativo. Nao correr nada sobre o HOME real
além do que e listado abaixo (sem sudo, pacman -S, yay, hms, home-manager,
nix build, stow, chsh no HOME real — exceto os passos explicitamente marcados).

## Sequencia

1) `sudo snapper -c root create -d "pre-cutover"`
   Ter um TTY aberto (Ctrl+Alt+F3) durante todo o processo.

2) `./setup_install.sh --stage=user-packages`
   Instala os pacotes CLI do utilizador (pacman). Confirma cada nome com
   `pacman -Si` / `yay -Si`; veja docs/SHELL-PORT.md para pacotes NAO
   VERIFICADO / NAO ENCONTRADO (ex. `gh` nao existe no pacman nem no AUR).

3) `./setup_install.sh --stage=zsh`
   Define /usr/bin/zsh (pacote zsh) como shell de login e faz `chsh` se o shell
   atual for o do Nix. Confirma com `getent passwd $USER` que o shell e
   `/usr/bin/zsh`.

4) `./setup_install.sh --stage=dotfiles --dry-run`
   (pre-voo: remove links para /nix/store, faz backup de ficheiros reais,
   cobre ~/.zshrc, ~/.zshenv, ~/.config/git/config, ~/.config/tmux/tmux.conf,
   cria ~/.config/git/identity se faltar, instala TPM).
   Depois: `./setup_install.sh --stage=dotfiles` (sem --dry-run).

5) Abrir um terminal novo + fazer login de teste no TTY; correr
   `tools/compare-shell.sh`; correr `which -a` para cada CLI (nada do
   ~/.nix-profile à frente do /usr/bin).

6) SÓ se tudo estiver igual: `home-manager uninstall` (confirma com
   `home-manager help`). O Nix so se decide mais tarde (NAO desinstalado
   automaticamente).

7) Reverter (se algo falhar): `stow -D`, `chsh` para o shell anterior,
   `snapper rollback`.

## Notas da etapa `nix`

`--stage=nix` imprime:
  "descontinuado: Home Manager substituído por pacman+stow (docs/MIGRATION-PHASE2.md)"
e NAO desinstala o Nix. No `stage_themes`, reporta o que da ponte Nix->Arch
ficou obsoleto (schemas GSettings e ícones do perfil Nix), sem remover.
