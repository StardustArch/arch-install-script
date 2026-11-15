# apps/spotify.sh — camada de apps (sem efeitos laterais ao ser sourceado)
APP_GROUP="Multimédia"
APP_DESC="Spotify + Spicetify (versão oficial fixa do Spicetify; sem spicetify-cli do nixpkgs/AUR — ver comentário abaixo)"

APP_PACMAN=(spotify)
APP_AUR=()
APP_FLATPAK=()

# Spicetify: binário oficial com versão fixa + sha256, instalado via install_release.
# 2026-11-15: NÃO usar spicetify-cli do nixpkgs (v2.42.1, desatualizado face ao Spotify)
# nem o spicetify-cli do AUR (falha a compilar: pnpm/esbuild). Rever quando o AUR
# voltar a funcionar; nesse ponto pode-se migrar APP_RELEASES para o pacote adequado.
APP_RELEASES=("spicetify|2.46.7|https://github.com/spicetify/cli/releases/download/v2.46.7/spicetify-2.46.7-linux-amd64.tar.gz|be73b8c82c445f0d5425ef6044d5d46330fb7a3413d81031225c71bba55bb3e2|spicetify")

# O ficheiro tar.gz traz o binário spicetify no topo, ao lado de
# CustomApps/Themes/Extensions/jsHelper, pelo que o install_release extrai o
# arquivo inteiro (não só o binário).

app_post() {
  local HOOK="/etc/pacman.d/hooks/spotify-spicetify.hook"
  if [ ! -f "$HOOK" ]; then
    # a+wr deixa /opt/spotify escrevível por qualquer utilizador local — é o que
    # a documentação do Spicetify pede. Alternativa: grupo dedicado + ACL.
    sudo install -Dm644 /dev/stdin "$HOOK" <<'EOF'
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = spotify
[Action]
Description = Permissões de escrita no Spotify (para o Spicetify)
When = PostTransaction
Exec = /usr/bin/bash -c 'chmod a+wr /opt/spotify && chmod -R a+wr /opt/spotify/Apps'
EOF
  fi
  # Aplicar uma vez agora (o hook cobre atualizações futuras do spotify)
  sudo chmod a+wr /opt/spotify
  sudo chmod -R a+wr /opt/spotify/Apps

  warn "Spicetify: abre o Spotify uma vez e fecha; depois corre 'spicetify backup apply'"
  warn "Marketplace: curl -fsSL https://raw.githubusercontent.com/spicetify/marketplace/main/resources/install.sh | sh  (só escreve em ~/.config/spicetify)"
  warn "Depois: 'spicetify apply'"
}
