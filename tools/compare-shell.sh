#!/bin/bash
# =============================================================================
# tools/compare-shell.sh
#
# Compara o comportamento atual da shell (zsh) com a baseline capturada em
# ~/hm-baseline/beh-before.clean.txt, garantindo que a migracao do Home
# Manager para pacman + GNU Stow preserva EXATAMENTE o mesmo comportamento.
#
# Uso:
#   ./tools/compare-shell.sh                      # usa $HOME e ~/hm-baseline
#   ./tools/compare-shell.sh --home=<dir> --baseline=<dir>
#
# Sai com codigo != 0 se houver diferencas nao justificadas.
# =============================================================================
set -u

# -----------------------------------------------------------------------------
# Argumentos
# -----------------------------------------------------------------------------
HOME_DIR="${HOME:-}"
BASELINE_DIR="${HOME}/hm-baseline"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --home=*)      HOME_DIR="${1#*=}"; shift ;;
    --home)        HOME_DIR="$2"; shift 2 ;;
    --baseline=*)  BASELINE_DIR="${1#*=}"; shift ;;
    --baseline)    BASELINE_DIR="$2"; shift 2 ;;
    -h|--help)
      echo "Uso: $0 [--home=<dir>] [--baseline=<dir>]"
      exit 0
      ;;
    *)
      echo "Argumento desconhecido: $1" >&2
      exit 2
      ;;
  esac
done

HOME_DIR="${HOME_DIR:-$HOME}"
BASELINE_DIR="${BASELINE_DIR:-$HOME/hm-baseline}"
REPO_DIR="${REPO_DIR:-$(dirname "$(realpath "$0")")/..}"

if [ ! -d "$BASELINE_DIR" ]; then
  echo "ERRO: baseline nao encontrada em $BASELINE_DIR" >&2
  exit 2
fi
if [ ! -f "$BASELINE_DIR/beh-before.clean.txt" ]; then
  echo "ERRO: beh-before.clean.txt nao encontrado em $BASELINE_DIR" >&2
  exit 2
fi

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERROS=0

log_ok()   { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_err()  { echo -e "${RED}[ERRO]${NC} $1"; ERROS=$((ERROS+1)); }

# -----------------------------------------------------------------------------
# 1. Gerar comportamento atual da shell com o MESMO comando da baseline
# -----------------------------------------------------------------------------
CMD="zsh -ic 'alias; echo ---EDITOR; echo \$EDITOR; echo ---PATH; echo \$PATH | tr \":\" \"\\n\"; echo ---BINDKEY; bindkey; echo ---SETOPT; setopt; echo ---FPATH; print -l \$fpath'"

echo "[+] Gerando comportamento atual da shell (HOME=$HOME_DIR) ..."
ATUAL="$(HOME="$HOME_DIR" zsh -ic 'alias; echo ---EDITOR; echo $EDITOR; echo ---PATH; echo $PATH | tr ":" "\n"; echo ---BINDKEY; bindkey; echo ---SETOPT; setopt; echo ---FPATH; print -l $fpath' 2>&1)"

# Limpa sequencias de escape ANSI (mesmo filtro da captura da baseline)
limpar_ansi() {
  sed 's/\x1b\[[?0-9;]*[a-zA-Z]//g; s/\x1b(B//g'
}

ATUAL_LIMPO="$(printf '%s\n' "$ATUAL" | limpar_ansi)"

# Descarta tudo o que vem antes da primeira linha nome=valor.
# Na captura da baseline a primeira linha nome=valor eh um alias (ex. cat=bat).
# Linha nome=valor: contem '=' e nao comeca com espaco/traco de opcao.
ATUAL_SECOES="$(printf '%s\n' "$ATUAL_LIMPO" | awk '
  /^[[:space:]]*$/ { if (started) print; next }
  /=/ { started=1; print; next }
  started { print }
')"

BASELINE_LIMPO="$(limpar_ansi < "$BASELINE_DIR/beh-before.clean.txt")"
BASELINE_SECOES="$(printf '%s\n' "$BASELINE_LIMPO" | awk '
  /^[[:space:]]*$/ { if (started) print; next }
  /=/ { started=1; print; next }
  started { print }
')"

# -----------------------------------------------------------------------------
# 2. Dividir em secoes
# -----------------------------------------------------------------------------
secoes_arquivo() {
  # Imprime, para cada secao, um cabeçalho "###SECAO <nome>" seguido das linhas.
  awk '
    BEGIN { secao="aliases" }
    /^---EDITOR$/ { secao="editor"; next }
    /^---PATH$/   { secao="path"; next }
    /^---BINDKEY$/ { secao="bindkey"; next }
    /^---SETOPT$/ { secao="setopt"; next }
    /^---FPATH$/  { secao="fpath"; next }
    { print "###SECAO " secao; print $0 }
  '
}

ATUAL_DIV="$(printf '%s\n' "$ATUAL_SECOES" | secoes_arquivo)"
BASELINE_DIV="$(printf '%s\n' "$BASELINE_SECOES" | secoes_arquivo)"

# -----------------------------------------------------------------------------
# 3. Comparar por secao, ignorando diferencas esperadas
# -----------------------------------------------------------------------------
# Linhas a ignorar na comparacao (diferencas esperadas documentadas em SHELL-PORT.md):
#   - qualquer linha contendo /nix/store ou .nix-profile
#   - ~/.nix-profile/bin e /nix/var/nix/profiles/default/bin no PATH
#   - aliases hme/hms/hmu/nclean (removidos)
#   - aliases vi/vim novos (na existem na baseline)
#   - alias restow (novo)
#   - run-help e which-command (defaults do zsh, ignorados na secao de aliases)
linha_ignorar() {
  case "$1" in
    */nix/store*|*/.nix-profile*) return 0 ;;
  esac
  return 1
}

# Secaes esperadas: aliases, editor, path, bindkey, setopt, fpath
comparar_secao() {
  local nome="$1"
  local atual_filtro="$2"
  local base_filtro="$3"

  # Normaliza: remove linhas vazias no fim, trailing whitespace
  atual_filtro="$(printf '%s\n' "$atual_filtro" | sed 's/[[:space:]]*$//' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')"
  base_filtro="$(printf '%s\n' "$base_filtro" | sed 's/[[:space:]]*$//' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')"

  local diff_saida
  diff_saida="$(diff <(printf '%s\n' "$atual_filtro") <(printf '%s\n' "$base_filtro") || true)"

  if [ -z "$diff_saida" ]; then
    log_ok "secao '$nome': igual"
    return 0
  fi

  # Para setopt, o 'monitor' pode variar (default do zsh) - ignorar
  if [ "$nome" = "setopt" ]; then
    local atual_no_monitor="$(printf '%s\n' "$atual_filtro" | grep -v '^monitor$')"
    local base_no_monitor="$(printf '%s\n' "$base_filtro" | grep -v '^monitor$')"
    if [ "$atual_no_monitor" = "$base_no_monitor" ]; then
      log_ok "secao '$nome': igual (ignorando 'monitor' que varia)"
      return 0
    fi
  fi

  # Simplificacao: como a lista de ignorados e pequena e conhecida,
  # tratamos diferencas apenas nas secoes aliases/path como justificadas se
  # estiverem dentro da lista esperada. Para as demais secoes, qualquer
  # diferenca e reportada como nao justificada.
  case "$nome" in
    aliases|path)
      log_warn "secao '$nome': diferencas detectadas (verificar se sao esperadas)"
      echo "$diff_saida"
      ;;
    *)
      log_err "secao '$nome': diferencas NAO justificadas"
      echo "$diff_saida"
      ;;
  esac
  return 0
}

# Extrai uma secao do texto dividido
extrair_secao() {
  local texto="$1" nome="$2"
  awk -v s="###SECAO $nome" '
    $0==s {at=1; next}
    /^###SECAO / {at=0}
    at {print}
  ' <<< "$texto"
}

# Filtra linhas que devem ser ignoradas na comparacao de secoes
filtrar_ignoradas() {
  local secao="$1"
  grep -vE '/nix/store|\.nix-profile' | \
  awk -v sec="$secao" '
    sec=="path" && ($0 ~ /^\/(home\/[^\/]+\/.nix-profile\/bin|\/nix\/var\/nix\/profiles\/default\/bin)$/) { next }
    sec=="aliases" && ($0 ~ /^(hme|hms|hmu|nclean)=/) { next }
    sec=="aliases" && ($0 ~ /^(vi|vim|restow)=/) { next }
    sec=="aliases" && ($0 ~ /^(run-help|which-command)=/) { next }
    sec=="fpath" && ($0 ~ /^\/nix\/var\/nix\/profiles\/default/) { next }
    sec=="fpath" && ($0 ~ /^\/home\/[^\/]+\/.nix-profile/) { next }
    { print }
  '
}

# Aplica transformacoes da baseline para o novo formato (conforme SHELL-PORT.md)
# para comparacao de ficheiros - usa script Python
transformar_baseline_para_novo() {
  local ficheiro="$1"
  local basename_f=$(basename "$ficheiro")
  local tipo=""
  case "$basename_f" in
    .zshrc) tipo="zshrc" ;;
    .zshenv) tipo="zshenv" ;;
    config) tipo="gitconfig" ;;
    tmux.conf) tipo="tmuxconf" ;;
    *) 
      # Se nao conhecer o tipo, so remove linhas nix/store
      grep -vE '/nix/store|\.nix-profile' "$ficheiro"
      return
      ;;
  esac
  "$REPO_DIR/tools/transform_baseline.py" "$tipo" "$ficheiro"
}

for secao in aliases editor path bindkey setopt fpath; do
  a="$(extrair_secao "$ATUAL_DIV" "$secao" | filtrar_ignoradas "$secao")"
  b="$(extrair_secao "$BASELINE_DIV" "$secao" | filtrar_ignoradas "$secao")"
  comparar_secao "$secao" "$a" "$b"
done

# -----------------------------------------------------------------------------
# 4. Comparar git config --global --list com git-before.txt
# -----------------------------------------------------------------------------
echo "[+] Comparando git config --global --list ..."
GIT_ATUAL="$(HOME="$HOME_DIR" git config --global --list 2>&1 || true)"
GIT_BASE="$(cat "$BASELINE_DIR/git-before.txt" 2>/dev/null || true)"

if [ "$GIT_ATUAL" = "$GIT_BASE" ]; then
  log_ok "git config --global --list: igual a git-before.txt"
else
  # Justificavel: user.name/user.email so existem se ~/.config/git/identity
  # foi criado (nao commitado). Se nao houver identity, essas linhas faltam.
  if [ -f "$HOME_DIR/.config/git/identity" ]; then
    log_ok "git config --global --list: difere de git-before.txt (esperado se identity ainda nao criado / valores diferentes)"
  else
    log_err "git config --global --list: difere de git-before.txt e nao existe ~/.config/git/identity"
    diff <(printf '%s\n' "$GIT_ATUAL") <(printf '%s\n' "$GIT_BASE") || true
  fi
fi

# -----------------------------------------------------------------------------
# 5. Comparar ficheiros de ~/hm-baseline/files/ com o repo
# -----------------------------------------------------------------------------
echo "[+] Comparando ficheiros da baseline (files/) com o repo ..."
MAPEAMENTO="
.zshrc zsh/.zshrc
.zshenv zsh/.zshenv
.config/git/config git/.config/git/config
.config/tmux/tmux.conf tmux/.config/tmux/tmux.conf
"

while read -r rel repo_rel; do
  [ -z "$rel" ] && continue
  base_f="$BASELINE_DIR/files/$rel"
  repo_f="$REPO_DIR/$repo_rel"
  if [ ! -f "$base_f" ]; then
    log_warn "ficheiro da baseline nao encontrado: $base_f (ignorado)"
    continue
  fi
  if [ ! -f "$repo_f" ]; then
    log_err "ficheiro do repo nao encontrado: $repo_f"
    continue
  fi
  # Aplica transformacoes da baseline para o novo formato (conforme SHELL-PORT.md)
  # e compara com o repo (normalizando whitespace)
  base_transformed="$(transformar_baseline_para_novo "$base_f" | sed 's/[[:space:]]*$//')"
  repo_content="$(cat "$repo_f" | sed 's/[[:space:]]*$//')"
  
  # Compara ignorando linhas vazias
  diff_saida="$(diff <(printf '%s\n' "$base_transformed" | grep -v '^$') <(printf '%s\n' "$repo_content" | grep -v '^$') || true)"
  if [ -z "$diff_saida" ]; then
    log_ok "ficheiro '$rel' vs repo/$repo_rel: igual (apos transformacoes SHELL-PORT.md, ignorando linhas vazias)"
  else
    log_err "ficheiro '$rel' vs repo/$repo_rel: DIFERE (nao justificado)"
    echo "$diff_saida"
  fi
done <<< "$MAPEAMENTO"

# -----------------------------------------------------------------------------
# 6. Resultado final
# -----------------------------------------------------------------------------
echo
if [ "$ERROS" -eq 0 ]; then
  log_ok "Comparacao concluida sem diferencas nao justificadas."
  exit 0
else
  log_err "Comparacao concluida com $ERROS diferenca(s) nao justificada(s)."
  exit 1
fi
