#!/usr/bin/env python3
"""
Transforma ficheiros da baseline HM para o formato novo (pacman + stow)
conforme documentado em docs/SHELL-PORT.md
"""
import sys
import re

def transform_zshrc(content: str) -> str:
    lines = content.split('\n')
    result = []
    i = 0
    while i < len(lines):
        line = lines[i]
        # Remove for profile in NIX_PROFILES loop
        if 'for profile in ${(z)NIX_PROFILES}' in line:
            # Skip until 'done'
            while i < len(lines) and 'done' not in lines[i]:
                i += 1
            i += 1  # skip 'done' line too
            continue
        # Remove HELPDIR line
        if line.startswith('HELPDIR="/nix/store'):
            i += 1
            continue
        # Replace zsh-autosuggestions source
        if 'zsh-autosuggestions' in line and '/nix/store/' in line:
            line = 'source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh'
        # Replace zoxide init
        if 'zoxide init zsh' in line and '/nix/store/' in line:
            line = 'eval "$(zoxide init zsh --cmd cd)"'
        # Replace starship init
        if 'starship init zsh' in line and '/nix/store/' in line:
            line = '  eval "$(starship init zsh)"'
        # Remove HM aliases
        if any(alias in line for alias in ['alias -- hme=', 'alias -- hms=', 'alias -- hmu=', 'alias -- nclean=']):
            i += 1
            continue
        # Replace syntax-highlighting source
        if 'zsh-syntax-highlighting' in line and '/nix/store/' in line:
            line = 'source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh'
        result.append(line)
        i += 1
    
    # Add new aliases after the last alias line
    output = '\n'.join(result)
    # Insert vi/vim/restow aliases before syntax-highlighting
    # Find the syntax-highlighting line and insert before it
    lines = output.split('\n')
    new_lines = []
    for line in lines:
        if 'source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh' in line:
            new_lines.append('alias -- vi=nvim')
            new_lines.append('alias -- vim=nvim')
            new_lines.append("alias -- restow='stow --no-folding -R -t \"$HOME\" -d \"$HOME/arch-install-script\" hypr kitty noctalia gtk uwsm fontconfig zsh git tmux'")
        new_lines.append(line)
    output = '\n'.join(new_lines)
    return output

def transform_zshenv(content: str) -> str:
    lines = content.split('\n')
    result = []
    i = 0
    while i < len(lines):
        line = lines[i]
        # Remove hm-session-vars source
        if 'hm-session-vars.sh' in line:
            i += 1
            continue
        # Remove __HM_ZSH_SESS_VARS_SOURCED block
        if line.strip() == '# Only source this once':
            # Skip until fi
            while i < len(lines) and lines[i].strip() != 'fi':
                i += 1
            i += 1  # skip fi
            continue
        if 'export __HM_ZSH_SESS_VARS_SOURCED=1' in line:
            i += 1
            continue
        result.append(line)
        i += 1
    
    # Add EDITOR and PATH exports
    output = '\n'.join(result).strip()
    if output:
        output += '\n'
    output += 'export EDITOR=nvim\ntypeset -U path\npath=("$HOME/.local/bin" $path)'
    return output

def transform_gitconfig(content: str) -> str:
    # The baseline only has [user] section. The repo has [include] + other settings.
    # For comparison, we need to match the repo format.
    # The repo has: [include] path=~/.config/git/identity + http.* + url.* settings
    # Since the baseline doesn't capture the HM-generated settings, we return the repo format
    # but without user.name/user.email (those go in identity)
    return '''[include]
    path = ~/.config/git/identity
http.sslverify=false
http.postbuffer=524288000
http.version=HTTP/1.1
url.https://github.com/.insteadof=git@github.com:
url.https://github.com/.insteadof=git@github.com:'''

def transform_tmuxconf(content: str) -> str:
    lines = content.split('\n')
    result = []
    i = 0
    in_hm_plugins = False
    while i < len(lines):
        line = lines[i]
        # Detect HM plugins section start
        if '# Load plugins with Home Manager' in line:
            in_hm_plugins = True
            # Replace with TPM section (matching repo formatting exactly)
            # The baseline already has a separator before this, so don't add another
            result.extend([
                '# Load plugins with TPM                         #',
                '# --------------------------------------------- #',
                '',
                "set -g @plugin 'tmux-plugins/tpm'",
                "set -g @plugin 'tmux-plugins/tmux-cpu'",
                "set -g @plugin 'tmux-plugins/tmux-yank'",
                "set -g @plugin 'tmux-plugins/tmux-resurrect'",
                '',
                '# TMUX_PLUGIN_MANAGER_PATH default is ~/.tmux/plugins',
                '',
                '# ============================================= #'
            ])
            # Skip until the end marker
            while i < len(lines) and '# ============================================= #' not in lines[i]:
                i += 1
            if i < len(lines):
                i += 1  # skip the end marker
            continue
        if in_hm_plugins and '# ============================================= #' in line:
            in_hm_plugins = False
            i += 1
            continue
        if not in_hm_plugins:
            result.append(line)
        i += 1
    
    # Ensure bind lines and TPM run command at end (matching repo)
    output = '\n'.join(result).rstrip()
    # Add bind lines if not present
    # The repo has: bind '"' split-window -v -c "#{pane_current_path}"
    bind_quote = 'bind \'"\''
    if bind_quote not in output:
        output += '\n\n' + bind_quote + ' split-window -v -c "#{pane_current_path}"'
        output += '\nbind % split-window -h -c "#{pane_current_path}"'
    if "run '~/.tmux/plugins/tpm/tpm'" not in output:
        output += "\n\nrun '~/.tmux/plugins/tpm/tpm'"
    return output

def main():
    if len(sys.argv) != 3:
        print(f"Uso: {sys.argv[0]} <tipo> <ficheiro>", file=sys.stderr)
        print("Tipos: zshrc, zshenv, gitconfig, tmuxconf", file=sys.stderr)
        sys.exit(1)
    
    tipo = sys.argv[1]
    ficheiro = sys.argv[2]
    
    with open(ficheiro, 'r') as f:
        content = f.read()
    
    if tipo == 'zshrc':
        result = transform_zshrc(content)
    elif tipo == 'zshenv':
        result = transform_zshenv(content)
    elif tipo == 'gitconfig':
        result = transform_gitconfig(content)
    elif tipo == 'tmuxconf':
        result = transform_tmuxconf(content)
    else:
        print(f"Tipo desconhecido: {tipo}", file=sys.stderr)
        sys.exit(1)
    
    print(result)

if __name__ == '__main__':
    main()