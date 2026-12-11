#!/usr/bin/env bash
# apps.sh — camada opcional de aplicações. Fonte única: apps/*.sh
# Uso: ./apps.sh --plan | --install [--only a,b] [--yes] [--dry-run]
#   --with-apps / --no-apps são tratados pelo core (setup_install.sh).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPS_DIR="$SCRIPT_DIR/apps"
LIB_DIR="$SCRIPT_DIR/lib"
STATE_DIR="$HOME/.local/state/arch-install-script"
INSTALLED_FILE="$STATE_DIR/apps-installed.tsv"

# Funções de instalação manual (install_release / doctor_manual_installs)
# shellcheck source=./lib/manual-installs.sh
source "$LIB_DIR/manual-installs.sh"

# Lê os metadados de um módulo num subshell (não instala nada, sem efeitos laterais)
app_meta() { # <nome> -> GROUP|DESC|PACMAN|AUR|FLATPAK
  ( APP_GROUP="Outros"; APP_DESC=""; APP_PACMAN=(); APP_AUR=(); APP_FLATPAK=()
    # shellcheck disable=SC1090
    source "$APPS_DIR/$1.sh"
    printf '%s|%s|%s|%s|%s\n' "$APP_GROUP" "$APP_DESC" "${APP_PACMAN[*]:-}" "${APP_AUR[*]:-}" "${APP_FLATPAK[*]:-}" )
}

# Lista as instalações manuais (APP_RELEASES) de um módulo:
# cada linha: nome|versão|url|sha256|binários
app_releases() {
  ( APP_RELEASES=()
    # shellcheck disable=SC1090
    source "$APPS_DIR/$1.sh"
    if [ ${#APP_RELEASES[@]} -gt 0 ]; then printf '%s\n' "${APP_RELEASES[@]}"; fi )
}

all_apps() { local f; for f in "$APPS_DIR"/*.sh; do basename "$f" .sh; done; }

selected_apps() { # respeita --only
  if [ -n "${ONLY:-}" ]; then tr ',' '\n' <<<"$ONLY"; else all_apps; fi
}

plan() {
  local a g d p u f r line
  echo "Vai ser instalado:"
  while read -r a; do
    IFS='|' read -r g d p u f <<<"$(app_meta "$a")"
    printf '\n  [%s] %s — %s\n' "$g" "$a" "$d"
    [ -z "$p" ] || printf '      pacman : %s\n' "$p"
    [ -z "$u" ] || printf '      AUR    : %s   (compila PKGBUILD da comunidade)\n' "$u"
    [ -z "$f" ] || printf '      flatpak: %s\n' "$f"
    while read -r line; do
      [ -z "$line" ] && continue
      IFS='|' read -r rn rv ru rs rb <<<"$line"
      printf '      release: %s %s (sha256 verificado) → %s\n' "$rn" "$rv" "$rb"
    done < <(app_releases "$a")
    if ( source "$APPS_DIR/$a.sh" 2>/dev/null; declare -F app_post >/dev/null ); then
      printf '      pós-instalação: sim (ver apps/%s.sh)\n' "$a"
    fi
  done < <(selected_apps)
  echo
}

regista_instalacao() { # <app> <método> <detalhe>
  mkdir -p "$STATE_DIR"
  grep -v "^$1	" "$INSTALLED_FILE" 2>/dev/null > "$INSTALLED_FILE.tmp" || true
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$(date '+%Y-%m-%d %H:%M')" >> "$INSTALLED_FILE.tmp"
  mv "$INSTALLED_FILE.tmp" "$INSTALLED_FILE"
}

install_apps() {
  local a g d p u f fez line rn rv ru rs rb
  while read -r a; do
    IFS='|' read -r g d p u f <<<"$(app_meta "$a")"
    echo ">> $a"
    fez=0
    [ -z "$p" ] || { run sudo pacman -S --needed --noconfirm $p; fez=1; }
    [ -z "$u" ] || { run yay -S --needed --noconfirm $u; fez=1; }
    [ -z "$f" ] || { run flatpak install -y flathub $f; fez=1; }

    while read -r line; do
      [ -z "$line" ] && continue
      IFS='|' read -r rn rv ru rs rb <<<"$line"
      if [ -n "${DRY:-}" ]; then
        echo "   (dry-run) install_release $rn $rv $ru $rs $rb (sha256 verificado)"
      else
        install_release "$rn" "$rv" "$ru" "$rs" "$rb"
        fez=1
      fi
    done < <(app_releases "$a")

    if ( source "$APPS_DIR/$a.sh" 2>/dev/null; declare -F app_post >/dev/null ); then
      if [ -n "${DRY:-}" ]; then
        echo "   (dry-run) app_post de apps/$a.sh (não executado)"
      else
        ( source "$APPS_DIR/$a.sh"; app_post )
        fez=1
      fi
    fi

    if [ "$fez" -eq 1 ] && [ -z "${DRY:-}" ]; then
      regista_instalacao "$a" "apps" "instalado pela camada de apps"
    fi
  done < <(selected_apps)
}

run() { if [ -n "${DRY:-}" ]; then echo "   (dry-run) $*"; else "$@"; fi; }

MODE=""; ONLY=""; YES=""; DRY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --plan) MODE=plan ;; --install) MODE=install ;;
    --only) ONLY="$2"; shift ;; --yes) YES=1 ;; --dry-run) DRY=1 ;;
    *) echo "opção desconhecida: $1" >&2; exit 2 ;;
  esac; shift
done
case "$MODE" in
  plan) plan ;;
  install)
    plan
    if [ -z "$YES" ]; then
      [ -t 0 ] || { echo "Sem terminal interativo: usa --yes para confirmar."; exit 1; }
      read -rp "Instalar isto? [y/N] " r; [[ "$r" =~ ^[yY]$ ]] || { echo "Cancelado."; exit 0; }
    fi
    install_apps ;;
  *) echo "Uso: $0 --plan | --install [--only a,b] [--yes] [--dry-run]"; exit 2 ;;
esac
