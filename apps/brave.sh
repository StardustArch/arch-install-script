# apps/brave.sh — camada de apps (sem efeitos laterais ao ser sourceado)
APP_GROUP="Navegadores"
APP_DESC="Navegador Brave (pacote pendente de confirmação — ver TODO abaixo)"

# TODO: confirmar nome exato do pacote. O repo só indica o navegador em
# hypr/.config/hypr/config/variables.lua (BROWSER="brave"); não declara um
# pacote a instalar. Pendente de 'yay -Si brave' (ou equivalente) antes de
# preencher APP_PACMAN.
APP_PACMAN=()
APP_AUR=(brave-bin)
APP_FLATPAK=()
APP_RELEASES=()

app_post() {
  warn "Brave: o tema vem do template comunitário 'brave' do Noctalia."
  warn "Na primeira vez, carregue a pasta ~/.local/state/noctalia/community-templates/brave"
  warn "em brave://extensions (Developer mode → Load unpacked)."

  # Remove configuração legada de XWayland, caso exista
  rm -f "$HOME/.config/BraveSoftware/Brave-Browser/chromium-flags.conf"

  # Wayland nativo sem flicker em GPU antiga (AMD Mobility Radeon HD 5650 / r600g)
  local FLAGS_FILE="$HOME/.config/brave-flags.conf"
  mkdir -p "$(dirname "$FLAGS_FILE")"
  cat <<'EOF' > "$FLAGS_FILE"
--ozone-platform=wayland
--enable-wayland-ime
--disable-gpu-compositing
EOF
}
