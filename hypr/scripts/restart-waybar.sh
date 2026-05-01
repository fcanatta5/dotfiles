#!/usr/bin/env bash
set -u

CONFIG="$HOME/.config/waybar/config.jsonc"
STYLE="$HOME/.config/waybar/style.css"

pkill -x waybar >/dev/null 2>&1 || true
sleep 0.25

if [ -f "$CONFIG" ] && [ -f "$STYLE" ]; then
    waybar -c "$CONFIG" -s "$STYLE" >/tmp/waybar.log 2>&1 &
else
    waybar >/tmp/waybar.log 2>&1 &
fi
