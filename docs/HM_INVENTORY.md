# HM_INVENTORY — Inventário do Home Manager

**Repo:** `arch-install-script`  
**Branch:** `docs/hm-inventory`  
**Objetivo:** listar tudo o que o Home Manager gere hoje para decidir se se substitui por **pacman (camada sistema) + GNU Stow (dotfiles do utilizador)**.

Este documento é apenas um **inventário (somente leitura)**. Não declara a decisão final; estrutura os factos para que a decisão de largar o home-manager possa ser tomada com base no que está realmente a ser gerido.

---

## 1. Arquitetura atual

| Camada | Ferramenta | Onde fica no repo | O que gere |
|--------|-----------|-------------------|------------|
| Sistema | **pacman** (+ yay AUR) | `setup_install.sh` (etapas `packages`, `qt`, …), `apps.sh` | Hyprland, kitty, greetd, tuigreet, noctalia, drivers, GTK/Qt, temas de cursor/ícones, fontes do sistema, apps opcionais (brave/spotify/vscodium) |
| Utilizador | **Nix Home Manager** | `nix/.config/home-manager/` | Pacotes CLI do utilizador, shell (zsh/starship/zoxide/yazi/tmux), editor (neovim), git, GTK settings, dotfiles (hypr/kitty/noctalia/uwsm/fontconfig/qt6ct), script vscode-theme.sh |
| Apps opcionais | **apps.sh** | `apps/*.sh`, `lib/manual-installs.sh` | brave (pendente), spotify + spicetify (versão fixa), vscodium + extensões |

O ficheiro `OWNERSHIP.md` já estabelece uma divisão de princípio: **pacman = sistema**, **Nix Home Manager = utilizador**. A pergunta em aberto é se a camada utilizador pode ser inteiramente refeita com `pacman` (pacotes) + `GNU Stow` (dotfiles), deixando de depender do Nix para o utilizador.

---

## 2. Inventário por módulo do Home Manager

Todos os caminhos abaixo são relativos a `nix/.config/home-manager/`.

### 2.1 `flake.nix` + `home.nix` (raiz)

| Item | O que faz | Notas para migração |
|------|-----------|---------------------|
| `flake.nix` | Entrada do flake. Pin `nixpkgs/nixos-25.11` e `home-manager/release-25.11` via `flake.lock`. Cria `homeConfigurations."$USER"`. | O `flake.lock` dá reprodutibilidade exata de versões. Com pacman+stow perde-se este pin automático; cada pacote e cada versão de dotfile fica solto. |
| `home.nix` | Define `home.username`, `home.homeDirectory`, `home.stateVersion = "25.11"`. Importa os 6 módulos. Define `home.sessionVariables` (`XDG_DATA_DIRS`), `dconf.enable = true`, `dconf.settings` (fontes GTK), `fonts.fontconfig.enable`, `programs.home-manager.enable = true`. | `sessionVariables` → `.zshenv`/`.profile`. `dconf.enable` + `dconf.settings` → precisa do serviço `dconf` a correr e escritas via `dconf write` (não é um simples ficheiro). `programs.home-manager.enable` → deixa de fazer sentido sem o HM. |

### 2.2 `modules/packages.nix` — pacotes CLI do utilizador

```nix
home.packages = (with pkgs; [
  eza bat ripgrep fzf fd jq tldr fastfetch lazygit gh
  grim slurp swappy wl-clipboard dconf
  glib gsettings-desktop-schemas
]);
```

| Pacote | Disponível em pacman oficial? | Notas |
|--------|------------------------------|-------|
| eza | Sim (community) | |
| bat | Sim (extra) | |
| ripgrep | Sim (extra) | |
| fd | Sim (extra) | |
| fzf | Sim (community) | |
| jq | Sim (extra) | |
| tldr | Sim (community) | |
| fastfetch | Sim (community/extra) | |
| lazygit | Sim (community) | |
| gh | Sim (extra) | |
| grim | Sim (extra) | |
| slurp | Sim (extra) | |
| swappy | AUR/comunidade (verificar) | |
| wl-clipboard | Sim (extra) | |
| dconf | Sim (extra) | |
| glib | Sim (base) | |
| gsettings-desktop-schemas | Sim (extra) | |

**Veredito deste módulo:** **baixa dificuldade.** Todos passam para um único grupo de pacotes no `setup_install.sh` (etapa `packages` ou nova etapa `user-packages`).

### 2.3 `modules/git.nix` — configuração do git

```nix
programs.git = {
  enable = true;
  settings.user = { name = "StardustArch"; email = "<email>"; };
};
```

- Gere: `~/.gitconfig` (user.name, user.email).
- Migração para Stow: **trivial.** Um ficheiro `gitconfig` num diretório stow (ex. `stow/git/gitconfig`) linkado para `~/.gitconfig`.

### 2.4 `modules/editor.nix` — neovim

```nix
programs.neovim = { enable = true; defaultEditor = true; viAlias = true; vimAlias = true; };
```

- Pacote: `neovim` (pacman extra).
- Dotfiles: `~/.config/nvim/` (se existirem no repo; neste módulo só está a ativação do programa, não há `home.file` para nvim neste repo).
- Migração: pacman `neovim` + stow da pasta `nvim` se houver configuração própria.

### 2.5 `modules/shell.nix` — zsh, starship, zoxide, yazi, tmux

| Sub-item | O que gere | Pacman | Stow | Dificuldade |
|----------|-----------|--------|------|-------------|
| `programs.zsh` | Ativa zsh, completion, autosuggestion, syntax highlighting, `initContent` (`fastfetch`), aliases `ll`/`ls`/`cat`/`update`/`hms`/`hmu`/`nclean`/`hme`, `dotDir = $HOME` | `zsh` (base) | `~/.zshrc`, `~/.zshenv`, `~/.config/zsh/` | Média — aliases `hms`/`hmu`/`nclean` referem-se ao próprio HM e precisam de ser reescritos ou removidos |
| `programs.starship` | Starship prompt + integração zsh | `starship` (community) | `~/.config/starship.toml` | Baixa |
| `home.sessionPath` | Adiciona `$HOME/.local/bin` ao PATH | — | `~/.zshenv` / `~/.profile` | Baixa |
| `programs.zoxide` | zoxide + integração zsh | `zoxide` (community, verificar) | — (config via `zoxide init zsh` no `.zshrc`) | Baixa |
| `programs.yazi` | yazi + integração zsh, shell wrapper `y` | `yazi` (verificar) | `~/.config/yazi/` | Baixa |
| `programs.tmux` | tmux (mouse, base-index 1, prefix C-a, vi mode, plugins cpu/yank/resurrect, binds de split) | `tmux` (extra) | `~/.tmux.conf` + plugins (tpm) | Média — plugins do tmux (tpm) não são pacotes pacman; instalam-se via git clone ou manual |

**Veredito deste módulo:** média dificuldade. O maior atrito é a dependência circular dos aliases `hms`/`hmu` (`home-manager switch`, `nix flake update`) que deixam de existir sem o Nix.

### 2.6 `modules/theming.nix` — GTK settings (ficheiros estáticos)

```nix
home.file = {
  ".config/gtk-3.0/settings.ini".text = '...gtk-theme-name = adw-gtk3 ... gtk-icon-theme-name = Papirus-Dark ...';
  ".config/gtk-4.0/settings.ini".text = '...';
};
```

- Gere: `~/.config/gtk-3.0/settings.ini` e `~/.config/gtk-4.0/settings.ini`.
- Requer que `adw-gtk-theme`, `papirus-icon-theme`, `bibata-cursor-theme` estejam instalados (já estão na etapa `packages` do pacman).
- Migração para Stow: **baixa dificuldade.** São ficheiros de texto estáticos.

### 2.7 `modules/desktop.nix` — dotfiles do utilizador (a maior parte da superfície do HM)

| Ficheiro gerido | Origem no repo | Notas |
|-----------------|----------------|-------|
| `~/.config/hypr/colors.conf` | Gerado dinamicamente do tema activo (ler `~/.cache/current_theme`, paleta embutida no Nix) | Cores consumidas por `hyprtoolkit.conf`. Gerado pelo HM a cada `switch`. |
| `~/.config/uwsm/env` | Texto inline no Nix | `XCURSOR_THEME=Bibata-Modern-Ice`, `XCURSOR_SIZE=24`. |
| `~/.config/hypr/hyprland.lua` | `source` de `../../../../hypr/.config/hypr/hyprland.lua` | Já vive no repo (`hypr/`). |
| `~/.config/hypr/xdph.conf` | `source` de `hypr/.config/hypr/xdph.conf` | Já vive no repo. |
| `~/.config/hypr/config/` | `source` recursivo de `hypr/.config/hypr/config/` (12 ficheiros `.lua`) | Já vive no repo. |
| `~/.config/hypr/hyprtoolkit.conf` | `source` de `hypr/.../hyprtoolkit.conf` | Já vive no repo. |
| `~/.config/hypr/wallpapers/` | `source` recursivo de `hypr/.../wallpapers/` | Já vive no repo. |
| `~/.config/kitty/kitty.conf` | `source` de `kitty/.config/kitty/kitty.conf` | Já vive no repo. |
| `~/.config/noctalia/config.toml` | `source` de `noctalia/.config/noctalia/config.toml` | Já vive no repo. |
| `~/.config/hypr/scripts/vscode-theme.sh` | Texto inline no Nix | Script para mudar tema do VSCodium; candidato a remoção (comentário no próprio ficheiro). |

**Veredito deste módulo:** a maioria dos dotfiles já está no repo em `hypr/`, `kitty/`, `noctalia/` e é apenas *declarada* via `home.file.source`. Migrar para Stow significa deixar de usar `home.file` e passar a linkar essas mesmas pastas/ficheiros com `stow`. A parte que não é triviais é o `colors.conf` gerado dinamicamente do tema (precisaria de um script shell que leia `~/.cache/current_theme` e escreva o `colors.conf`).

### 2.8 `modules/fonts.nix` — fontconfig + qt6ct

| Ficheiro | Conteúdo | Problema conhecido |
|----------|----------|--------------------|
| `~/.config/fontconfig/fonts.conf` | Aliases `sans-serif`/`monospace` com CaskaydiaCove Nerd Font, JetBrainsMono Nerd Font, Noto Color Emoji | Requer pacote `fontconfig` no sistema e `fc-cache`. |
| `~/.config/qt6ct/qt6ct.conf` | Configuração completa do qt6ct | **Caminho hardcoded** `/home/stardust/.config/qt6ct/colors/noctalia.conf` — não é portátil entre utilizadores. |

---

## 3. Inventário consolidado — o que migraria

### 3.1 Para pacman (pacotes de utilizador que saem do HM)

```
eza bat ripgrep fzf fd jq tldr fastfetch lazygit gh
grim slurp swappy wl-clipboard dconf glib gsettings-desktop-schemas
neovim zsh starship zoxide yazi tmux fontconfig
```

A maioria já está ou é trivial de adicionar na etapa `packages` de `setup_install.sh`. `swappy` e `yazi` devem ser confirmados (oficiais vs AUR).

### 3.2 Para GNU Stow (dotfiles de utilizador)

Estrutura sugerida (exemplo):

```
stow/
├── git/           → ~/.gitconfig
├── zsh/           → ~/.zshrc ~/.zshenv
├── starship/      → ~/.config/starship.toml
├── tmux/          → ~/.tmux.conf
├── yazi/          → ~/.config/yazi/
├── nvim/          → ~/.config/nvim/
├── gtk/           → ~/.config/gtk-3.0/settings.ini, ~/.config/gtk-4.0/settings.ini
├── hypr/          → ~/.config/hypr/  (já existe no repo)
├── kitty/         → ~/.config/kitty/ (já existe no repo)
├── noctalia/      → ~/.config/noctalia/ (já existe no repo)
├── uwsm/          → ~/.config/uwsm/env
├── fontconfig/    → ~/.config/fontconfig/fonts.conf
└── qt6ct/         → ~/.config/qt6ct/qt6ct.conf
```

Os diretórios `hypr/`, `kitty/`, `noctalia/` já existem na raiz do repo; com Stow bastaria stowá-los diretamente em `~/.config` em vez de declará-los via `home.file.source`.

### 3.3 Difíceis / dependentes do Nix (não têm equivalente 1:1 em stow)

| Item | Por que é difícil sem o HM |
|------|---------------------------|
| `dconf.enable = true` + `dconf.settings` | Não é um ficheiro; é uma base de dados DConf. Precisa do serviço `dconf` a correr e de `dconf write`/`dconf load` por sessão. |
| `programs.home-manager.enable = true` | Auto-gerência do HM; deixa de existir sem o HM. |
| `flake.nix` / `flake.lock` | Pin reprodutível de versões (nixpkgs 25.11, HM 25.11). Pacman não dá este pin atómico. |
| `home.sessionVariables` (`XDG_DATA_DIRS`) | Tem de ir para `.zshenv`/`.profile` manualmente. |
| `home.sessionPath` (`$HOME/.local/bin`) | Tem de ir para `.zshenv`/`.profile`. |
| Aliases `hms` / `hmu` / `nclean` | Referenciam `home-manager switch` e `nix flake update`; deixam de fazer sentido. |
| `~/.config/hypr/colors.conf` (gerado) | Gerado dinamicamente pelo HM a partir do tema em cache; sem o HM precisa de um script shell próprio. |
| `~/.config/hypr/scripts/vscode-theme.sh` | Script inline no Nix; já marcado como candidato a remoção no próprio repo. |

---

## 4. Mapa de decisão (pacote / item → ação sugerida)

| Item | Hoje (HM) | Pacman disponível? | Stow viável? | Dificuldade | Ação sugerida se largar o HM |
|------|-----------|-------------------|--------------|-------------|------------------------------|
| Pacotes CLI (eza, bat, rg, fd, …) | `home.packages` | Sim (quase todos) | — | Baixa | Mover para etapa `packages`/`user-packages` do `setup_install.sh` |
| git config | `programs.git` | — | Sim (`~/.gitconfig`) | Baixa | Stow `git/` |
| neovim | `programs.neovim` | Sim | Sim (`~/.config/nvim`) | Baixa | Pacman `neovim` + stow |
| zsh + aliases | `programs.zsh` | Sim (`zsh`) | Sim (`~/.zshrc`) | Média | Reescrever aliases (remover `hms`/`hmu`/`nclean`) |
| starship | `programs.starship` | Sim | Sim (`starship.toml`) | Baixa | Pacman + stow |
| zoxide / yazi / tmux | `programs.*` | Sim (verificar) | Sim (tmux conf; yazi conf) | Baixa/Média | Pacman + stow |
| GTK settings | `theming.nix` | Temas já em pacman | Sim | Baixa | Stow `gtk/` |
| hypr/kitty/noctalia dotfiles | `desktop.nix` (source) | — | Sim | Baixa | Stow das pastas que já existem no repo |
| `uwsm/env` | `desktop.nix` | — | Sim | Baixa | Stow `uwsm/env` |
| `hypr/colors.conf` (gerado) | `desktop.nix` (gerado do tema) | — | Parcial | Média | Criar script shell que leia `~/.cache/current_theme` e escreva o `colors.conf` |
| fontconfig | `fonts.nix` | Sim (`fontconfig`) | Sim | Baixa | Pacman + stow `fonts.conf` |
| qt6ct.conf | `fonts.nix` | Sim (`qt6ct`) | Sim | Baixa | Corrigir caminho hardcoded `/home/stardust` → `$HOME` |
| dconf settings | `home.nix` (dconf.enable/settings) | Sim (`dconf`) | Não (base de dados) | Alta | `dconf write`/`load` no setup, ou manter GTK só via ficheiros ini |
| `home-manager.enable` | `home.nix` | — | Não | — | Desaparece com o HM |
| flake.lock (pin de versões) | `flake.nix` | Não | Não | — | Perde-se reprodutibilidade atómica do Nix |
| `vscode-theme.sh` | `desktop.nix` (inline) | — | Sim | Baixa | Mover para `apps/vscode.sh` ou remover (já marcado candidato a remoção) |

---

## 5. Riscos / trade-offs de largar o Home Manager

1. **Perda de rollback atómico.** O `home-manager switch -b backup` cria gerações reversíveis. Com pacman+stow não há gerações; um `stow` mal-feito ou um pacote quebrado é restaurado à mão.
2. **Perda do `flake.lock`.** O Nix pin versions exatas (nixpkgs 25.11, HM 25.11). Pacman atualiza continuamente; a reprodução exata do ambiente requer outra estratégia (ex. lista de pacotes versionada).
3. **DConf não é um ficheiro.** `dconf.enable` + `dconf.settings` no HM gerem a base de dados DConf. Sem o HM, fontes GTK e outras definições DConf precisam de `dconf write` ou de manter apenas os ficheiros `settings.ini` (que não são lidos por todas as aplicações GTK).
4. **Caminho hardcoded.** `fonts.nix` já hardcodes `/home/stardust` no `qt6ct.conf`. Qualquer migração deve corrigir isto para `$HOME` ou variável de utilizador.
5. **setup_install.sh precisa de reescrita.** A etapa `nix` (instalação do Nix via Determinate, ativação de flakes, `home-manager switch`) teria de ser substituída por instalação de pacotes de utilizador e execução de `stow`. O `stage_themes` (ponte Nix→Arch) também fica parcialmente obsoleto.
6. **Noctalia continua a gerir parte do desktop.** O Noctalia gere wallpaper, cores, Qt theme via templates. Isso é independente do HM e não muda com a migração.

---

## 6. Veredito preliminar (não é decisão final)

- **Fácil de largar o HM:** pacotes CLI, git, neovim, starship, zoxide, yazi, tmux, GTK `settings.ini`, fontconfig, qt6ct.conf (corrigindo o hardcode), e todos os dotfiles que já vivem em `hypr/`, `kitty/`, `noctalia/`.
- **Médio:** zsh (aliases `hms`/`hmu`/`nclean` dependem do Nix), tmux plugins (tpm), `hypr/colors.conf` gerado dinamicamente.
- **Difícil / talvez não valha a pena:** DConf settings (`dconf.enable`/`dconf.settings`) e o `flake.lock` (reprodutibilidade).

**Sugestão de abordagem:** não fazer "big bang". Manter o HM para o que é difícil (DConf, pin de versões) e mover para pacman+stow apenas o que é trivial, ou fazer a migração completa e aceitar perder o rollback atómico e o `flake.lock`, substituindo por um script de instalação bem versionado.

---

## 7. Próximos passos se decidir largar o HM

1. Criar lista definitiva de pacotes de utilizador para a etapa `packages` (ou nova etapa `user-packages`) do `setup_install.sh`.
2. Estruturar diretório `stow/` na raiz do repo com os dotfiles.
3. Reescrever aliases do zsh (remover `hms`/`hmu`/`nclean`; adicionar `stow` re-apply).
4. Substituir geração do `hypr/colors.conf` por script shell (ou manter no Noctalia).
5. Corrigir caminho hardcoded `/home/stardust` em `qt6ct.conf`.
6. Decidir o que fazer com DConf (manter HM só para isso, ou usar `dconf write` no setup).
7. Atualizar `README.md` e `OWNERSHIP.md` para refletir a nova divisão pacman + stow.
