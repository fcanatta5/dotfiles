#!/usr/bin/env bash

# ==============================
# HYPRLAND RICE MANAGER (ADVANCED)
# ==============================
# Objetivo:
# - Troca de tema global consistente
# - Sistema modular
# - Pronto para dotfiles públicos
# - Sem pywal (engine próprio de cores)

set -e

BASE_DIR="$HOME/.config/hypr-rice"
THEMES_DIR="$BASE_DIR/themes"
CACHE_DIR="$BASE_DIR/cache"
CURRENT_THEME_FILE="$BASE_DIR/current"

mkdir -p "$CACHE_DIR"

# ==============================
# UTILS
# ==============================
log() { echo "[RICE] $1"; }
error() { echo "[ERROR] $1"; exit 1; }

# ==============================
# COLOR ENGINE (CORE DO SISTEMA)
# ==============================
load_colors() {
  local theme="$1"
  source "$THEMES_DIR/$theme/colors.sh"

  # Exporta para uso global
  export BG FG ACCENT ALT URGENT
}

# Gera arquivos derivados (cache)
generate_templates() {
  local theme="$1"

  log "Gerando templates dinâmicos..."

  # Waybar
  envsubst < "$THEMES_DIR/$theme/templates/waybar.css" > "$CACHE_DIR/waybar.css"

  # Rofi
  envsubst < "$THEMES_DIR/$theme/templates/rofi.rasi" > "$CACHE_DIR/rofi.rasi"

  # Hyprland
  envsubst < "$THEMES_DIR/$theme/templates/hypr.conf" > "$CACHE_DIR/hypr.conf"
}

# ==============================
# APPLY FUNCTIONS
# ==============================
apply_hypr() {
  ln -sf "$CACHE_DIR/hypr.conf" "$HOME/.config/hypr/theme.conf"
  hyprctl reload
}

apply_waybar() {
  ln -sf "$CACHE_DIR/waybar.css" "$HOME/.config/waybar/style.css"
  pkill waybar || true
  waybar &
}

apply_rofi() {
  ln -sf "$CACHE_DIR/rofi.rasi" "$HOME/.config/rofi/theme.rasi"
}

apply_gtk() {
  gsettings set org.gnome.desktop.interface gtk-theme "$GTK_THEME"
  gsettings set org.gnome.desktop.interface icon-theme "$ICON_THEME"
  gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME"
}

apply_qt() {
  export QT_QPA_PLATFORMTHEME=qt5ct
}

apply_terminal() {
  ln -sf "$THEMES_DIR/$1/alacritty.yml" "$HOME/.config/alacritty/theme.yml"
}

apply_wallpaper() {
  swww img "$THEMES_DIR/$1/wallpaper.jpg" --transition-type any
}

apply_misc() {
  # hooks opcionais
  if [ -f "$THEMES_DIR/$1/post_apply.sh" ]; then
    bash "$THEMES_DIR/$1/post_apply.sh"
  fi
}

# ==============================
# VALIDATION
# ==============================
validate_theme() {
  local theme="$1"

  [ -d "$THEMES_DIR/$theme" ] || error "Tema não existe"
  [ -f "$THEMES_DIR/$theme/colors.sh" ] || error "colors.sh ausente"
}

# ==============================
# MAIN APPLY PIPELINE
# ==============================
apply_theme() {
  local theme="$1"

  validate_theme "$theme"

  log "Aplicando tema: $theme"

  load_colors "$theme"
  generate_templates "$theme"

  apply_hypr
  apply_waybar
  apply_rofi
  apply_gtk
  apply_qt
  apply_terminal "$theme"
  apply_wallpaper "$theme"
  apply_misc "$theme"

  echo "$theme" > "$CURRENT_THEME_FILE"

  log "Tema aplicado com sucesso"
}

# ==============================
# LIST / CURRENT
# ==============================
list_themes() {
  ls "$THEMES_DIR"
}

current_theme() {
  cat "$CURRENT_THEME_FILE"
}

# ==============================
# CLI
# ==============================
case "$1" in
  apply)
    apply_theme "$2"
    ;;
  list)
    list_themes
    ;;
  current)
    current_theme
    ;;
  *)
    echo "Uso: rice {apply <tema>|list|current}"
    ;;
esac

# ==============================
# STRUCTURE EXPECTED
# ==============================
# themes/
#   nord/
#     colors.sh
#     wallpaper.jpg
#     alacritty.yml
#     templates/
#       waybar.css
#       rofi.rasi
#       hypr.conf
#     post_apply.sh (opcional)

# ==============================
# DIFERENCIAL DESSE SISTEMA
# ==============================
# - NÃO usa pywal
# - Engine própria de cores
# - Templates dinâmicos (envsubst)
# - Modular e extensível
# - Ideal para dotfiles públicos
# - Separação clara entre lógica e tema
