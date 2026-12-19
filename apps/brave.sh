# apps/brave.sh — camada de apps (sem efeitos laterais ao ser sourceado)
APP_GROUP="Navegadores"
APP_DESC="Navegador Brave (pacote pendente de confirmação — ver TODO abaixo)"

# TODO: confirmar nome exato do pacote. O repo só indica o navegador em
# hypr/.config/hypr/config/variables.lua (BROWSER="brave"); não declara um
# pacote a instalar. Pendente de 'yay -Si brave' (ou equivalente) antes de
# preencher APP_PACMAN.
APP_PACMAN=()
APP_AUR=()
APP_FLATPAK=()
APP_RELEASES=()

app_post() {
  warn "Brave: o tema vem do template comunitário 'brave' do Noctalia."
  warn "Na primeira vez, carregue a pasta ~/.local/state/noctalia/community-templates/brave"
  warn "em brave://extensions (Developer mode → Load unpacked)."

  # Mitigar flicker/renderização do Electron em Wayland (Hyprland)
  # GPU antiga (AMD HD 5650M): forçar XWayland via ozone-platform=x11
  CHROMIUM_FLAGS="$HOME/.config/BraveSoftware/Brave-Browser/chromium-flags.conf"
  mkdir -p "$(dirname "$CHROMIUM_FLAGS")"
  if [ ! -f "$CHROMIUM_FLAGS" ]; then
    echo "Criando chromium-flags.conf para o Brave..."
    cat <<EOF > "$CHROMIUM_FLAGS"
--ozone-platform=x11
--ozone-platform-hint=auto
--enable-features=UseOzonePlatform
EOF
  else
    echo "chromium-flags.conf já existe. Adicionando --ozone-platform=x11 se faltar..."
    if ! grep -q -- '--ozone-platform=x11' "$CHROMIUM_FLAGS"; then
      echo '--ozone-platform=x11' >> "$CHROMIUM_FLAGS"
    fi
  fi
}
