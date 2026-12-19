# SHELL-PORT.md — Tabela de substituicoes Home Manager -> pacman + Stow

Documenta, item a item, o que saiu do Home Manager e onde passou a viver.
Usado pela FASE 1 e pela FASE 3 (compare-shell.sh ignora so as linhas aqui
registadas ao comparar ficheiros de ~/hm-baseline/files/ com o repo).

Convenção: campos marcados `NAO VERIFICADO` nao puderam ser confirmados por
falta de acesso ao pacman -Ql / instalacao real (a regra da FASE proibe correr
pacman -S sobre o HOME real). Caminhos seguem a convencao do Arch.

## 1. zsh (.zshrc) — original (HM) -> novo (pacman + stow)

| Item | Original (Home Manager) | Novo (pacman + stow) | Status |
|------|-------------------------|----------------------|--------|
| ciclos fpath | `for profile in ${(z)NIX_PROFILES}; do fpath+=...` | **removido** (sem equivalente no Arch) | removido |
| HELPDIR | `HELPDIR="/nix/store/...zsh-5.9/share/zsh/$ZSH_VERSION/help"` | **removido** (sem equivalente no Arch) | removido |
| compinit | `autoload -U compinit && compinit` | mantido, igual | igual |
| zsh-autosuggestions | `source /nix/store/...zsh-autosuggestions-0.7.1/.../zsh-autosuggestions.zsh` | `source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh` | NAO VERIFICADO (caminho por convencao Arch) |
| ZSH_AUTOSUGGEST_STRATEGY | `=(history)` | mantido, igual | igual |
| zoxide | `eval "$(/nix/store/...zoxide-0.9.9/bin/zoxide init zsh --cmd cd)"` | `eval "$(zoxide init zsh --cmd cd)"` (via PATH) | igual |
| starship | `eval "$(/nix/store/...starship-1.24.2/bin/starship init zsh)"` | `eval "$(starship init zsh)"` (via PATH) | igual |
| yazi funcao `y` | mesmo corpo, `yazi "$@" --cwd-file="$tmp"` | mantido, igual (yazi via PATH) | igual |
| historico (HISTSIZE/SAVEHIST/HISTFILE/opts) | igual | mantido, igual | igual |
| fastfetch | `initContent` do HM | chamada direta `fastfetch` no .zshrc | igual |
| alias cat | `cat=bat` | mantido | igual |
| alias ll | `ll='eza -l -g --icons'` | mantido | igual |
| alias ls | `ls='eza --icons'` | mantido | igual |
| alias update | `update='sudo pacman -Syu'` | mantido | igual |
| alias hme | `hme='cd ... && $EDITOR flake.nix'` | **removido** (referencia HM) | removido |
| alias hms | `hms='home-manager switch ...'` | **removido** (referencia HM) | removido |
| alias hmu | `hmu='nix flake update ... && hms'` | **removido** (referencia HM) | removido |
| alias nclean | `nclean='nix-collect-garbage -d'` | **removido** (referencia Nix) | removido |
| alias vi | (executavel ~/.nix-profile/bin/vi via editor.nix viAlias) | `alias vi=nvim` | novo |
| alias vim | (executavel ~/.nix-profile/bin/vim via editor.nix vimAlias) | `alias vim=nvim` | novo |
| alias restow | — | `restow='stow --no-folding -R -t "$HOME" -d "$HOME/arch-install-script" hypr kitty noctalia gtk uwsm fontconfig zsh git tmux'` | novo |
| syntax-highlighting | `source /nix/store/...zsh-syntax-highlighting-0.8.0/.../zsh-syntax-highlighting.zsh` (ULTIMO a carregar) | `source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh` (ULTIMO a carregar) | NAO VERIFICADO |
| ZSH_HIGHLIGHT_HIGHLIGHTERS | `+=()` | mantido | igual |
| run-help / which-command | defaults do zsh (run-help=man, which-command=whence) | ignorados (defaults) | igual |
| modo vi | EDITOR contem "vi" -> bindkey -A viins main | NAO se acrescenta `bindkey -e` nem `bindkey -v` | igual |

## 2. zsh (.zshenv) — original (HM) -> novo (pacman + stow)

| Item | Original (HM) | Novo | Status |
|------|---------------|------|--------|
| hm-session-vars | `. "/nix/store/...hm-session-vars.sh/etc/profile.d/hm-session-vars.sh"` | **removido** | removido |
| __HM_ZSH_SESS_VARS_SOURCED | `if [[ -z "$__HM_ZSH_SESS_VARS_SOURCED" ]]; then export ...=1; fi` | **removido** | removido |
| PATH | `export PATH=...` (via hm-session-vars) | `typeset -U path` + `path=("$HOME/.local/bin" $path)` | alterado: o HM evitava duplicados com `__HM_ZSH_SESS_VARS_SOURCED`; o `typeset -U` faz o mesmo |
| PATH | vinha do HM (sessionPath) | `export PATH="$HOME/.local/bin:$PATH"` | igual |

## 3. environment.d/10-home-manager.conf -> destino das variaveis

O ficheiro gerado pelo HM exportava so:
```
LOCALE_ARCHIVE_2_27=/nix/store/...glibc-locales-2.40-224/lib/locale/locale-archive
```

Destino: **apagar**. NAO se copia o XDG_DATA_DIRS com o Nix à frente (o objetivo e elimina-lo).
As variaveis de sessão systemd relevantes (PATH, EDITOR) passam a viver em:
- `~/.zshenv`: `EDITOR=nvim`, `path=("$HOME/.local/bin" $path)`
- `~/.config/uwsm/env`: `PATH="$HOME/.local/bin:$PATH` (formato ja usado pelo ficheiro)
- `LOCALE_ARCHIVE_2_27`: nao e transferida (era apenas do perfil Nix glibc).

## 4. git (.config/git/config) — original (HM) -> novo (stow)

| Item | Original (HM) | Novo | Status |
|------|---------------|------|--------|
| user.name | `programs.git.settings.user.name = "StardustArch"` | `~/.config/git/identity` (nao commitado, criado por GIT_NAME/GIT_EMAIL ou interativo) | igual (via include) |
| user.email | `programs.git.settings.user.email = "paulojoaocandrinho4@gmail.com"` | `~/.config/git/identity` | igual (via include) |
| http.sslverify / postbuffer / version / url.insteadof | mantido no ficheiro `git/.config/git/config` | mantido, igual | igual |
| include path | — | `path = ~/.config/git/identity` | novo |

## 5. tmux (.config/tmux/tmux.conf) — original (HM) -> novo (stow + TPM)

| Item | Original (HM) | Novo | Status |
|------|---------------|------|--------|
| default-terminal | `screen` | mantido | igual |
| base-index / pane-base-index | `1` | mantido | igual |
| status-keys / mode-keys | `vi` | mantido | igual |
| prefix | `C-a` | mantido | igual |
| mouse / focus-events / aggressive-resize / clock-mode-style / escape-time / history-limit | igual | mantido | igual |
| binds de split | `"`, `%` com `pane_current_path` | mantido | igual |
| plugins cpu/yank/resurrect | `run-shell /nix/store/...` | TPM: `set -g @plugin 'tmux-plugins/tpm'`, `'tmux-cpu'`, `'tmux-yank'`, `'tmux-resurrect'` + `run '~/.tmux/plugins/tpm/tpm'` | novo (TPM) |
| TMUX_PLUGIN_MANAGER_PATH | — | padrao do TPM e `~/.tmux/plugins` (definido implicitamente por `run '~/.tmux/plugins/tpm/tpm'`) | igual (padrao TPM) |

## 6. Pacotes stow (raiz do repo)

| Pacote | O que liga |
|--------|------------|
| zsh | `~/.zshrc`, `~/.zshenv` |
| git | `~/.config/git/config` (include de `~/.config/git/identity`, nao commitado) |
| tmux | `~/.config/tmux/tmux.conf` |

Cada pacote tem `.stow-local-ignore` so quando necessario (nenhum dos tres precisa, pois nao ha pastas a ignorar).
