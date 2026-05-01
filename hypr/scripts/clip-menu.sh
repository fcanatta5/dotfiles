#!/usr/bin/env bash
set -u

if ! command -v cliphist >/dev/null 2>&1 || ! command -v wl-copy >/dev/null 2>&1; then
    notify-send "Clipboard" "Instale wl-clipboard e cliphist." 2>/dev/null || true
    exit 1
fi

if command -v wofi >/dev/null 2>&1; then
    selection="$(cliphist list | wofi --dmenu --prompt "Clipboard" --width 720 --height 420)"
else
    notify-send "Clipboard" "wofi não está instalado." 2>/dev/null || true
    exit 1
fi

[ -n "${selection:-}" ] && printf '%s' "$selection" | cliphist decode | wl-copy
