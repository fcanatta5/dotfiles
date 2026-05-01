#!/usr/bin/env bash
set -u

WALLPAPER="${1:-$HOME/.config/hypr/wallpapers/arch-hyprland.png}"

notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Wallpaper" "$1"
    fi
}

if [ ! -f "$WALLPAPER" ]; then
    notify "Arquivo não encontrado: $WALLPAPER"
    echo "[wallpaper] arquivo não encontrado: $WALLPAPER" >&2
    exit 1
fi

if ! command -v hyprpaper >/dev/null 2>&1; then
    notify "hyprpaper não está instalado. Use: sudo pacman -S hyprpaper"
    echo "[wallpaper] hyprpaper não encontrado" >&2
    exit 1
fi

if ! pgrep -x hyprpaper >/dev/null 2>&1; then
    hyprpaper >/tmp/hyprpaper.log 2>&1 &
    sleep 0.7
fi

# IPC do hyprpaper: carrega a imagem, aplica por monitor real e limpa wallpapers inativos.
hyprctl hyprpaper preload "$WALLPAPER" >/dev/null 2>&1 || true

mapfile -t MONITORS < <(hyprctl monitors 2>/dev/null | awk '/^Monitor / {print $2}')

if [ "${#MONITORS[@]}" -eq 0 ]; then
    hyprctl hyprpaper wallpaper ",$WALLPAPER" >/dev/null 2>&1 || {
        notify "Falha ao aplicar wallpaper. Veja /tmp/hyprpaper.log"
        exit 1
    }
else
    for monitor in "${MONITORS[@]}"; do
        hyprctl hyprpaper wallpaper "$monitor,$WALLPAPER" >/dev/null 2>&1 || true
    done
fi

hyprctl hyprpaper unload unused >/dev/null 2>&1 || hyprctl hyprpaper unload all >/dev/null 2>&1 || true
