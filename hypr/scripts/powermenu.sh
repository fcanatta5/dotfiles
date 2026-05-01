#!/usr/bin/env bash
set -u

menu=' Bloquear
󰤄 Suspender
 Sair do Hyprland
 Reiniciar
 Desligar'

choice="$(printf "%b" "$menu" | wofi --dmenu --prompt "Sistema" --width 360 --height 260 2>/dev/null || true)"

case "$choice" in
    *Bloquear*) hyprlock ;;
    *Suspender*) systemctl suspend ;;
    *Hyprland*) hyprctl dispatch exit ;;
    *Reiniciar*) systemctl reboot ;;
    *Desligar*) systemctl poweroff ;;
esac
