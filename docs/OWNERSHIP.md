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

## 2) O que fica com o pacman vs o que fica com o Nix

* **pacman (camada sistema):** tudo o que se integra com o sistema —
  setuid, unidades systemd, drivers, GUI, GTK/GLib/dconf, portais
  (xdg-desktop-portal), display manager, servidor de som, etc.
* **Nix Home Manager (camada utilizador):** terminal, shell e dotfiles do
  utilizador (zsh, starship, neovim, tmux, aliases, ficheiros de config
  geridos pelo Home Manager).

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
| `~/.config/gtk-3.0/settings.ini` | Home Manager (read-only) | nix/.../modules/theming.nix |
| `~/.config/gtk-4.0/settings.ini` | Home Manager (read-only) | nix/.../modules/theming.nix |
| `~/.config/uwsm/env` | Home Manager (read-only) | nix/.../modules/desktop.nix |
| `noctalia.css`, `noctalia.conf`, `*.colors` | Noctalia | Noctalia (templates / control center) |
| `qt6ct.conf` | script (ini_set) | setup_install.sh, etapa qt |
| `kdeglobals` | script (ini_set) | setup_install.sh, etapa qt |
| `~/.config/VSCodium/User/settings.json` | camada de apps | apps/vscode.sh (app_post) |

Ficheiros do Home Manager são read-only para o utilizador: alteram-se no
repo e aplicam-se com `hms` (`home-manager switch`).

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
