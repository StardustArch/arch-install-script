#!/usr/bin/env bash
# tests/manual-installs.test.sh
# Teste de lib/manual-installs.sh com HOME temporário e tarball falsa via file://.
# Nunca toca na rede nem no $HOME real.
set -euo pipefail

PASS=0
FAIL=0

assert_eq() { # <desc> <esperado> <obtido>
  if [ "$2" = "$3" ]; then
    echo "PASS: $1"
    PASS=$((PASS + 1))
  else
    echo "FAIL: $1 (esperado='$2' obtido='$3')"
    FAIL=$((FAIL + 1))
  fi
}

assert_contains() { # <desc> <palheiro> <agulha>
  if printf '%s' "$2" | grep -qF -- "$3"; then
    echo "PASS: $1"
    PASS=$((PASS + 1))
  else
    echo "FAIL: $1 (não encontrado '$3' em '$2')"
    FAIL=$((FAIL + 1))
  fi
}

assert_exists() { # <desc> <caminho>
  if [ -e "$2" ]; then
    echo "PASS: $1"
    PASS=$((PASS + 1))
  else
    echo "FAIL: $1 (faltava '$2')"
    FAIL=$((FAIL + 1))
  fi
}

assert_not_exists() { # <desc> <caminho>
  if [ ! -e "$2" ]; then
    echo "PASS: $1"
    PASS=$((PASS + 1))
  else
    echo "FAIL: $1 (não devia existir '$2')"
    FAIL=$((FAIL + 1))
  fi
}

# --- ambiente isolado -------------------------------------------------------
TEST_HOME="$(mktemp -d)"
export HOME="$TEST_HOME"
export OPT_DIR="$HOME/.local/opt"
export BIN_DIR="$HOME/.local/bin"
export STATE_FILE="$HOME/.local/state/arch-install-script/manual-installs.tsv"

# shellcheck source=../lib/manual-installs.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/manual-installs.sh"

# tarball falsa: um único ficheiro executável 'spicetify' no topo do arquivo
TARBALL_DIR="$(mktemp -d)"
printf '#!/bin/sh\necho spicetify-fake\n' > "$TARBALL_DIR/spicetify"
chmod +x "$TARBALL_DIR/spicetify"
tar -czf "$TARBALL_DIR/spicetify.tar.gz" -C "$TARBALL_DIR" spicetify
TARBALL_SHA="$(sha256sum "$TARBALL_DIR/spicetify.tar.gz" | cut -d' ' -f1)"
TARBALL_URL="file://$TARBALL_DIR/spicetify.tar.gz"

# curl falso que regista chamadas e FALHA na segunda (prova idempotência)
CALL_LOG="$(mktemp)"
curl() {
  echo "$*" >> "$CALL_LOG"
  if [ "$(grep -cF -- "$*" "$CALL_LOG")" -gt 1 ]; then
    echo "curl chamado duas vezes para o mesmo URL!" >&2
    return 1
  fi
  local out=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -o|--output) out="$2"; shift 2 ;;
      *) shift ;;
    esac
  done
  cp "$TARBALL_DIR/spicetify.tar.gz" "$out"
}

echo "== Teste 1: instala + link + estado =="
if install_release spicetify 2.46.7 "$TARBALL_URL" "$TARBALL_SHA" spicetify; then
  :
else
  echo "FAIL: install_release devolveu erro na primeira execução"
  FAIL=$((FAIL + 1))
fi
assert_exists "binário extraído"            "$OPT_DIR/spicetify/2.46.7/spicetify"
assert_exists "symlink current"             "$OPT_DIR/spicetify/current"
assert_exists "symlink em BIN_DIR"          "$BIN_DIR/spicetify"
assert_contains "estado registado (TSV)"    "$(cat "$STATE_FILE")" "spicetify	2.46.7	$TARBALL_URL"
[ -x "$BIN_DIR/spicetify" ] && { echo "PASS: symlink em BIN_DIR é executável"; PASS=$((PASS + 1)); } || { echo "FAIL: symlink não executável"; FAIL=$((FAIL + 1)); }
assert_contains "curl chamado uma vez"      "$(cat "$CALL_LOG")" "$TARBALL_URL"

echo "== Teste 2: segunda execução (idempotente, sem refazer download) =="
CALL_LOG="$(mktemp)"
if install_release spicetify 2.46.7 "$TARBALL_URL" "$TARBALL_SHA" spicetify; then
  :
else
  echo "FAIL: install_release devolveu erro na segunda execução"
  FAIL=$((FAIL + 1))
fi
[ ! -s "$CALL_LOG" ] && { echo "PASS: curl não chamado de novo"; PASS=$((PASS + 1)); } || { echo "FAIL: curl foi re-chamado"; FAIL=$((FAIL + 1)); }
assert_exists "symlink mantido" "$BIN_DIR/spicetify"

echo "== Teste 3: sha256 errado é recusado e não deixa lixo =="
if install_release spicetify 9.9.9 "$TARBALL_URL" "0000000000000000000000000000000000000000000000000000000000000000" spicetify 2>/dev/null; then
  echo "FAIL: deveria ter falhado com sha256 errado"
  FAIL=$((FAIL + 1))
else
  echo "PASS: install_release recusou sha256 errado"; PASS=$((PASS + 1))
fi
assert_not_exists "não cria destino com versão errada" "$OPT_DIR/spicetify/9.9.9"
assert_not_exists "não cria destino com versão errada" "$OPT_DIR/spicetify/9.9.9"
assert_not_exists "não cria symlink com versão errada" "$BIN_DIR/spicetify-errado"
if ! grep -q "9.9.9" "$STATE_FILE" 2>/dev/null; then
  echo "PASS: versão errada não registada no estado"; PASS=$((PASS + 1))
else
  echo "FAIL: versão errada registada no estado"; FAIL=$((FAIL + 1))
fi
# tmp não fica para trás
tmp_count="$(find "$OPT_DIR" -name 'tmp.*' 2>/dev/null | wc -l)"
[ "$tmp_count" -eq 0 ] && { echo "PASS: sem ficheiros tmp esquecidos"; PASS=$((PASS + 1)); } || { echo "FAIL: ficheiros tmp esquecidos"; FAIL=$((FAIL + 1)); }

echo "== Teste 4: doctor deteta link partido =="
ln -sfn "$OPT_DIR/nao-existe/1.0/x" "$BIN_DIR/link-partido"
out="$(doctor_manual_installs)"
assert_contains "doctor reporta link partido" "$out" "link partido: $BIN_DIR/link-partido"
rm -f "$BIN_DIR/link-partido"
out="$(doctor_manual_installs)"
assert_contains "doctor sem links partidos" "$out" "sem links partidos"

echo
echo "RESULTADO: $PASS passou, $FAIL falhou"
rm -rf "$TARBALL_DIR" "$TEST_HOME"
[ "$FAIL" -eq 0 ]
