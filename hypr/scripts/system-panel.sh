#!/usr/bin/env bash
set -u

LOGO_PATH="$HOME/.config/hypr/wallpapers/arch-hyprland.png"

read_cpu_line() {
    awk '/^cpu / {print $2, $3, $4, $5, $6, $7, $8, $9, $10}' /proc/stat
}

cpu_percent() {
    local a b
    a="$(read_cpu_line)"
    sleep 0.20
    b="$(read_cpu_line)"

    awk -v A="$a" -v B="$b" 'BEGIN {
        split(A, x, " ");
        split(B, y, " ");
        idle1 = x[4] + x[5];
        idle2 = y[4] + y[5];
        total1 = 0; total2 = 0;
        for (i = 1; i <= 9; i++) {
            total1 += x[i];
            total2 += y[i];
        }
        totald = total2 - total1;
        idled = idle2 - idle1;
        if (totald <= 0) {
            print "0%";
        } else {
            printf "%d%%", (100 * (totald - idled) / totald);
        }
    }'
}

mem_summary() {
    free -h | awk '/^Mem:/ {printf "%s / %s (%d%%)", $3, $2, int(($3/$2)*100)}'
}

highest_temp() {
    python3 - <<'PY'
from pathlib import Path
vals = []
for path in Path('/sys/class/hwmon').glob('hwmon*/temp*_input'):
    try:
        value = int(path.read_text().strip()) / 1000
        if 0 < value < 130:
            vals.append(value)
    except Exception:
        pass
if not vals:
    for path in Path('/sys/class/thermal').glob('thermal_zone*/temp'):
        try:
            value = int(path.read_text().strip()) / 1000
            if 0 < value < 130:
                vals.append(value)
        except Exception:
            pass
print(f"{max(vals):.0f}°C" if vals else "N/D")
PY
}

battery_summary() {
    local bat cap stat
    bat="$(find /sys/class/power_supply -maxdepth 1 -type d -name 'BAT*' | head -n1)"
    if [ -n "$bat" ] && [ -f "$bat/capacity" ]; then
        cap="$(cat "$bat/capacity")"
        stat="$(cat "$bat/status" 2>/dev/null || echo 'Unknown')"
        printf "%s%% (%s)" "$cap" "$stat"
    else
        printf "Sem bateria"
    fi
}

host_model() {
    local vendor model
    vendor="$(cat /sys/devices/virtual/dmi/id/sys_vendor 2>/dev/null || true)"
    model="$(cat /sys/devices/virtual/dmi/id/product_name 2>/dev/null || true)"
    if [ -n "$vendor$model" ]; then
        printf "%s %s" "$vendor" "$model" | sed 's/  */ /g'
    else
        hostnamectl chassis 2>/dev/null || hostname
    fi
}

fallback_fetch() {
    local distro cpu gpu disk
    distro="$(grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"')"
    cpu="$(awk -F: '/Model name/ {gsub(/^ +/, "", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null)"
    gpu="$(lspci 2>/dev/null | awk '/VGA|3D|Display/ {sub(/^.*: /, ""); print; exit}')"
    disk="$(df -h / | awk 'NR==2 {printf "%s / %s (%s)", $3, $2, $5}')"
    printf "\033[1;36m󰍛 Notebook / Hardware\033[0m\n"
    printf "  󰌢 Modelo     : %s\n" "$(host_model)"
    printf "   Sistema    : %s\n" "${distro:-N/D}"
    printf "   Kernel     : %s\n" "$(uname -r)"
    printf "   CPU        : %s\n" "${cpu:-N/D}"
    printf "  󰢮 GPU        : %s\n" "${gpu:-N/D}"
    printf "   Memória    : %s\n" "$(mem_summary)"
    printf "   Disco /    : %s\n" "${disk:-N/D}"
    printf "  󰍹 Sessão     : Hyprland\n\n"
    printf "\033[38;5;245mDica: instale fastfetch para abrir o dashboard com imagem na kitty.\033[0m\n\n"
}

render_dashboard() {
    clear
    printf "\033[1;38;5;111m󰍹  Dashboard do Sistema — Hyprland\033[0m\n"
    printf "\033[38;5;245m%s  |  %s\033[0m\n\n" "$(date '+%d/%m/%Y %H:%M:%S')" "$(host_model)"

    if command -v fastfetch >/dev/null 2>&1; then
        if [ -f "$LOGO_PATH" ]; then
            fastfetch \
                --logo "$LOGO_PATH" \
                --logo-type kitty \
                --logo-width 28 \
                --structure Title:Separator:Host:OS:Kernel:Uptime:Packages:Shell:WM:Terminal:CPU:GPU:Memory:Disk:Display:Battery 2>/dev/null \
            || fastfetch --structure Title:Separator:Host:OS:Kernel:Uptime:Packages:Shell:WM:Terminal:CPU:GPU:Memory:Disk:Display:Battery 2>/dev/null \
            || fallback_fetch
        else
            fastfetch --structure Title:Separator:Host:OS:Kernel:Uptime:Packages:Shell:WM:Terminal:CPU:GPU:Memory:Disk:Display:Battery 2>/dev/null || fallback_fetch
        fi
    else
        fallback_fetch
    fi

    printf "\033[1;35m󰾆  Resumo ao vivo\033[0m\n"
    printf "   CPU: %-10s" "$(cpu_percent)"
    printf "   RAM: %-22s" "$(mem_summary)"
    printf "   Temp: %-8s" "$(highest_temp)"
    printf "  󰁹 Bateria: %s\n\n" "$(battery_summary)"

    printf "\033[1;33m󰓅  Processos que mais usam CPU\033[0m\n"
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -8
    printf "\n\033[1;32m󰾆  Processos que mais usam RAM\033[0m\n"
    ps -eo pid,comm,%cpu,%mem --sort=-%mem | head -8

    printf "\n\033[38;5;245mAtualiza automaticamente a cada 4 segundos. Feche a janela para sair.\033[0m\n"
}

#panel_cmd='while true; do render_dashboard; sleep 4; done;'

if command -v kitty >/dev/null 2>&1; then
    export -f read_cpu_line cpu_percent mem_summary highest_temp battery_summary host_model fallback_fetch render_dashboard
    kitty --class system-panel --title "Dashboard do Sistema" \
        -o background_opacity=0.92 \
        -o confirm_os_window_close=0 \
        -e bash -lc "$panel_cmd"
elif command -v alacritty >/dev/null 2>&1; then
    export -f read_cpu_line cpu_percent mem_summary highest_temp battery_summary host_model fallback_fetch render_dashboard
    alacritty --class system-panel -t "Dashboard do Sistema" -e bash -lc "$panel_cmd"
else
    notify-send "Dashboard do Sistema" "Instale kitty ou alacritty para abrir o painel." 2>/dev/null || true
    exit 1
fi
