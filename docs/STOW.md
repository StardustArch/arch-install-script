# STOW.md — Guia rápido de dotfiles com GNU Stow

Os dotfiles do desktop (hypr, kitty, noctalia, gtk, uwsm, fontconfig) são
geridos com **GNU Stow**: cada pacote é uma pasta na raiz do repo que espelha
a estrutura de `~/.config/`, e o `stow` cria symlinks de `~` para os ficheiros
do repo.

## Pacotes stow

| Pacote | O que liga |
|--------|------------|
| `hypr` | `~/.config/hypr/` (hyprland.lua, config/, hyprtoolkit.conf, colors.conf, wallpapers/). Ignora `legacy/` via `.stow-local-ignore`. |
| `kitty` | `~/.config/kitty/kitty.conf` |
| `noctalia` | `~/.config/noctalia/config.toml` |
| `gtk` | `~/.config/gtk-3.0/settings.ini`, `~/.config/gtk-4.0/settings.ini` |
| `uwsm` | `~/.config/uwsm/env` |
| `fontconfig` | `~/.config/fontconfig/fonts.conf` |
| `zsh` | `~/.zshrc`, `~/.zshenv` |
| `git` | `~/.config/git/config` (inclui `~/.config/git/identity`, nao commitado) |
| `tmux` | `~/.config/tmux/tmux.conf` |

## Adicionar um novo pacote

1. Crie a pasta `<nome>/.config/...` na raiz do repo, espelhando o destino em `~`.
2. Mova o ficheiro real de `~` para o repo (ou crie-o lá) e apague o original.
3. Se houver ficheiros/pastas a ignorar (ex. `legacy/`), crie `<nome>/.stow-local-ignore` com padrões de exclusão.
4. Adicione `<nome>` à variável `STOW_PACKAGES` em `setup_install.sh` (função `stage_dotfiles`).
5. Faça `git add` dos novos ficheiros e commit.

## Antes de aplicar: teste a seco

Sempre rode primeiro com `--dry-run` (via `./setup_install.sh --stage=dotfiles --dry-run`) ou, diretamente com stow:

```bash
stow --no-folding -n -v -t "$HOME" -d "$REPO_DIR" hypr kitty noctalia gtk uwsm fontconfig zsh git tmux
```

O `--no-folding` é obrigatório: o Noctalia escreve noutros ficheiros das mesmas
pastas (gtk.css, noctalia.css, …), por isso as pastas têm de continuar reais.

## Aplicar

```bash
./setup_install.sh --stage=dotfiles
```

ou diretamente:

```bash
stow --no-folding -R -t "$HOME" -d "$REPO_DIR" hypr kitty noctalia gtk uwsm fontconfig zsh git tmux
```

## Desfazer

Remover um pacote específico:

```bash
stow -D -t "$HOME" -d "$REPO_DIR" <nome>
```

Desfazer todos:

```bash
stow -D -t "$HOME" -d "$REPO_DIR" hypr kitty noctalia gtk uwsm fontconfig zsh git tmux
```

Os ficheiros reais que tinham sido movidos para backup ficam em
`~/.local/state/arch-install-script/backup/<timestamp>/`.

## Atenção

O Noctalia pode reescrever `~/.config/noctalia/config.toml` (via templates ou
control center). Como é um symlink para o repo, essas alterações aparecem no
`git status`. Revertam com `git checkout` no ficheiro do repo ou aceitem e
commitam.
