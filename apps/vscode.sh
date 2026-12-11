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
  VSCODE_DIR="$HOME/.config/VSCodium/User" # Caminho do 'codium' no Arch
  # Se usares 'code', o caminho é "$HOME/.config/Code/User"

  mkdir -p "$VSCODE_DIR"
  SETTINGS_FILE="$VSCODE_DIR/settings.json"

  if [ ! -f "$SETTINGS_FILE" ]; then
    echo "Criando settings.json padrão do VSCodium..."
    cat <<EOF > "$SETTINGS_FILE"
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

  # Mitigar flicker/renderização do Electron em Wayland (Hyprland)
  # GPU antiga (AMD HD 5650M): forçar XWayland via ozone-platform=x11
  CHROMIUM_FLAGS="$HOME/.config/VSCodium/chromium-flags.conf"
  mkdir -p "$(dirname "$CHROMIUM_FLAGS")"
  if [ ! -f "$CHROMIUM_FLAGS" ]; then
    echo "Criando chromium-flags.conf para o VSCodium..."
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
