# Regras de propriedade e instalação — arch-install-script

Objetivo: evitar que o mesmo programa chegue por três camadas diferentes
(Nix, pacman, AUR, binário manual) e que ninguém saiba quem é o dono de
qualquer ficheiro de configuração.

## 1) Ordem de preferência para ferramentas de terminal

Sempre nesta ordem:

1. **Nix** — `nix search nixpkgs` (ou `nixpkgs.#pkgs` do flake).
2. **pacman** — pacote oficial `[core]/[extra]/[community]`.
3. **AUR** — `yay -Si <pkg>`; confirma **versão** e se está marcado
   `Out-of-date`. Existir no AUR não basta: tem de ter a versão certa e
   compilar limpo.
4. Só então **install_release** (lib/manual-installs.sh): versão fixa +
   sha256 verificado, em `~/.local/opt/<nome>/<versão>` com symlink em
   `~/.local/bin`.

Existir não basta: tem de ter a versão certa e compilar.

## 2) O que fica com o pacman vs o que fica com o Nix vs o que fica com o Stow

* **pacman (camada sistema + utilizador):** todos os pacotes — CLI, shell,
  editor, ferramentas, GUI, GTK/Qt, display manager, servidores, etc.
  (inclui: zsh, neovim, tmux, git, starship, zoxide, yazi, eza, bat, …)
* **GNU Stow (camada utilizador — dotfiles):** symlinks para o repo,
  editáveis diretamente. Abrange: `hypr/`, `kitty/`, `noctalia/`, `gtk/`,
  `uwsm/`, `fontconfig/` (desktop) e `zsh/`, `git/`, `tmux/` (shell/CLI)
  em `~/` e `~/.config/`. Aplica-se com
  `stow --no-folding -R -t "$HOME" -d <repo> <pacotes>`.
* **Nix Home Manager:** NAO existe mais na camada de utilizador. O diretorio
  `nix/.config/home-manager` foi movido para `legacy/home-manager` (so
  referencia, nao desinstala o Nix).

## 3) Um dono por programa

Cada programa tem **um único dono**. Se o mesmo binário aparecer em mais
de um lado, remove-se das camadas sobrantes. Para saber quem ganha no
PATH:

```
which -a <programa>
```

O primeiro resultado é o dono efetivo na sessão atual.

## 4) Dono de cada ficheiro de configuração

| Ficheiro | Dono | Como é gerido |
|----------|------|---------------|
| `~/.config/gtk-3.0/settings.ini` | Stow (symlink para o repo) | `gtk/` pacote stow; editar no repo e `stow -R` |
| `~/.config/gtk-4.0/settings.ini` | Stow (symlink para o repo) | `gtk/` pacote stow; editar no repo e `stow -R` |
| `~/.config/uwsm/env` | Stow (symlink para o repo) | `uwsm/` pacote stow; editar no repo e `stow -R` |
| `~/.config/hypr/` (hyprland.lua, config/, hyprtoolkit.conf, colors.conf, wallpapers/) | Stow (symlink para o repo) | `hypr/` pacote stow; `hypr/legacy/` é ignorado (`.stow-local-ignore`) |
| `~/.config/kitty/kitty.conf` | Stow (symlink para o repo) | `kitty/` pacote stow |
| `~/.config/noctalia/config.toml` | Stow (symlink para o repo) | `noctalia/` pacote stow. **Nota:** o Noctalia pode reescrever este ficheiro via templates/control center; como é symlink para o repo, o `git status` mostrará essas alterações. |
| `~/.config/fontconfig/fonts.conf` | Stow (symlink para o repo) | `fontconfig/` pacote stow |
| `~/.zshrc`, `~/.zshenv` | Stow (symlink para o repo) | `zsh/` pacote stow |
| `~/.config/git/config` | Stow (symlink para o repo) | `git/` pacote stow. `~/.config/git/identity` e escrito pelo script (etapa dotfiles) e NAO e commitado. |
| `~/.config/tmux/tmux.conf` | Stow (symlink para o repo) | `tmux/` pacote stow. Plugins via TPM (`~/.tmux/plugins/tpm`). |
| `qt6ct.conf` | script (ini_set) | setup_install.sh, etapa qt |
| `kdeglobals` | script (ini_set) | setup_install.sh, etapa qt |
| `~/.config/git/identity` | script (criado na etapa dotfiles) | setup_install.sh, a partir de GIT_NAME/GIT_EMAIL ou interativo; NAO commitado. |
| `~/.config/VSCodium/User/settings.json` | camada de apps | apps/vscode.sh (app_post) |

Ficheiros escritos pelo script: `qt6ct.conf`, `kdeglobals`, `~/.config/git/identity`.
Ficheiros gerados pelo Noctalia: `noctalia.css/.conf/.colors`.
O Home Manager NAO gere mais nada na camada de utilizador.

## 5) Regra sobre `curl | sh`

Nunca `curl | sh` que edite ficheiros de shell (`.bashrc`, `.zshrc`,
profile, etc.).

**Exceção registada:** instalador do Marketplace do Spicetify
(`curl -fsSL .../marketplace/install.sh | sh`) — só escreve em
`~/.config/spicetify`, nunca toca em ficheiros de shell.

## 6) Exceções ativas

* **spicetify** — binário oficial fixo (v2.46.7) via `install_release`
  (lib/manual-installs.sh), porque o `spicetify-cli` do nixpkgs está
  desatualizado (v2.42.1, face ao Spotify) e o do AUR falha a compilar
  (pnpm/esbuild). Registo em apps/spotify.sh (comentário datado
  2026-11-15); rever quando o AUR voltar a compilar.
