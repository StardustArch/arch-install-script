#!/usr/bin/env bash
# lib/manual-installs.sh — instalações manuais versionadas para CLIs sem pacote
# em Nix/pacman/AUR (ex.: spicetify binário oficial).
#
# Contrato:
#   - Versão fixa + sha256 (recusa se não conferir).
#   - Idempotente: não rebaixa nem reextrai se a versão já estiver em <opt>/<nome>/<ver>.
#   - Guarda registo em <state> (TSV: nome	versão	url).
#   - doctor_manual_installs deteta links simbólicos partidos em <bin>.
#
# Variáveis sobrescritíveis via ambiente:
#   OPT_DIR   destino das extrações  (predef.: $HOME/.local/opt)
#   BIN_DIR   destino dos symlinks   (predef.: $HOME/.local/bin)
#   STATE_FILE ficheiro de registo   (predef.: $HOME/.local/state/arch-install-script/manual-installs.tsv)

OPT_DIR="${OPT_DIR:-$HOME/.local/opt}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
STATE_FILE="${STATE_FILE:-$HOME/.local/state/arch-install-script/manual-installs.tsv}"

log()   { echo -e "\033[0;32m[+] $*\033[0m"; }
warn()  { echo -e "\033[1;33m[!] $*\033[0m" >&2; }
err()   { echo -e "\033[0;31m[X] $*\033[0m" >&2; }

# install_release <nome> <versão> <url> <sha256> <binário[,binário...]>
# Descarrega, verifica sha256, extrai para OPT_DIR/nome/versão, cria/atualiza
# o symlink OPT_DIR/nome/current e symlinks em BIN_DIR para cada binário.
install_release() {
  local name="$1" ver="$2" url="$3" sha="$4" bins="$5"
  local dest="$OPT_DIR/$name/$ver" tmp b

  if [ ! -d "$dest" ]; then
    tmp="$(mktemp)"
    curl -fsSL "$url" -o "$tmp" || { rm -f "$tmp"; err "download falhou: $url"; return 1; }
    if [ "$(sha256sum "$tmp" | cut -d' ' -f1)" != "$sha" ]; then
      rm -f "$tmp"
      err "sha256 não confere para $name $ver"
      return 1
    fi
    mkdir -p "$dest" && tar -xf "$tmp" -C "$dest" || { rm -rf "$dest" "$tmp"; err "extração falhou para $name $ver"; return 1; }
    rm -f "$tmp"
    log "$name $ver extraído em $dest"
  else
    log "$name $ver já presente em $dest (ignorando download)"
  fi

  ln -sfn "$dest" "$OPT_DIR/$name/current"
  mkdir -p "$BIN_DIR"
  for b in ${bins//,/ }; do
    ln -sfn "$OPT_DIR/$name/current/$b" "$BIN_DIR/$(basename "$b")"
    log "ligado $BIN_DIR/$(basename "$b") -> $OPT_DIR/$name/current/$b"
  done

  mkdir -p "$(dirname "$STATE_FILE")"
  grep -v "^$name	" "$STATE_FILE" 2>/dev/null > "$STATE_FILE.tmp" || true
  printf '%s\t%s\t%s\n' "$name" "$ver" "$url" >> "$STATE_FILE.tmp"
  mv "$STATE_FILE.tmp" "$STATE_FILE"
}

doctor_manual_installs() {
  local broken
  broken="$(find "$BIN_DIR" -xtype l -print 2>/dev/null)" || true
  if [ -n "$broken" ]; then
    echo "$broken" | sed 's/^/link partido: /'
    return 0
  fi
  log "sem links partidos em $BIN_DIR"
}

# Só executa ajuda se o ficheiro for chamado diretamente (não ao ser sourceado)
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  cat <<EOF
Uso: source $0   (define install_release e doctor_manual_installs)

Variáveis: OPT_DIR BIN_DIR STATE_FILE
EOF
  exit 0
fi
