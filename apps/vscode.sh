# apps/vscode.sh — camada de apps (sem efeitos laterais ao ser sourceado)
# Lógica movida de setup_install.sh (etapa 'vscode'), comportamento idêntico.
APP_GROUP="Editores"
APP_DESC="VSCodium + extensões (settings.json base para o vscode-theme.sh do Noctalia)"

APP_PACMAN=()
APP_AUR=(vscodium-bin)
APP_FLATPAK=()
APP_RELEASES=()
EXTENSIONS=(
    # --- Estética ---
    "PKief.material-icon-theme"
    "yukina.nordavind"

    # --- Stack Web (Svelte, Vue) ---
    "svelte.svelte-vscode"
    "Vue.volar"
    "dbaeumer.vscode-eslint"
    "esbenp.prettier-vscode"
    "bradlc.vscode-tailwindcss"

    # --- Python ---
    "ms-python.python"

    # --- Utilitários ---
    "eamodio.gitlens"
    "EditorConfig.EditorConfig"

    # --- Opcional: Database (comentado por defeito) ---
    # "mtxr.sqltools"
    "cweijan.vscode-database-client2"
)

app_post() {
  local VSCODE_DIR="$HOME/.config/VSCodium/User" # Caminho do 'codium' no Arch
  mkdir -p "$VSCODE_DIR"
  local SETTINGS_FILE="$VSCODE_DIR/settings.json"

  if [ ! -f "$SETTINGS_FILE" ]; then
    echo "Criando settings.json padrão do VSCodium..."
    cat <<'EOF' > "$SETTINGS_FILE"
{
    "workbench.colorTheme": "Nightingale",
    "workbench.iconTheme": "material-icon-theme",
    "editor.fontFamily": "'JetBrainsMono Nerd Font', 'monospace'",
    "editor.fontLigatures": true,
    "editor.fontSize": 14,
    "window.menuBarVisibility": "toggle",
    "files.autoSave": "afterDelay"
}
EOF
  else
    echo "settings.json já existe. Mantendo configuração atual."
  fi

  # Remove configuração legada de XWayland, caso exista
  rm -f "$HOME/.config/VSCodium/chromium-flags.conf"

  # Wayland nativo sem flicker em GPU antiga (AMD Mobility Radeon HD 5650 / r600g)
  local FLAGS_FILE="$HOME/.config/codium-flags.conf"
  mkdir -p "$(dirname "$FLAGS_FILE")"
  cat <<'EOF' > "$FLAGS_FILE"
--ozone-platform=wayland
--enable-wayland-ime
--disable-gpu-compositing
EOF
}
