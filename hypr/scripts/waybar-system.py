#!/usr/bin/env python3
import json
import os
import subprocess
import time
from pathlib import Path

STATE = Path(f"/tmp/waybar-cpu-{os.getuid()}.json")


def read_cpu_total_idle():
    with open('/proc/stat', 'r', encoding='utf-8') as f:
        parts = f.readline().split()[1:]
    values = [int(x) for x in parts]
    idle = values[3] + (values[4] if len(values) > 4 else 0)
    total = sum(values)
    return total, idle


def cpu_percent():
    now_total, now_idle = read_cpu_total_idle()
    now = time.time()
    previous = None
    if STATE.exists():
        try:
            previous = json.loads(STATE.read_text())
        except Exception:
            previous = None
    STATE.write_text(json.dumps({'total': now_total, 'idle': now_idle, 'time': now}))
    if not previous:
        return 0
    total_delta = now_total - int(previous.get('total', now_total))
    idle_delta = now_idle - int(previous.get('idle', now_idle))
    if total_delta <= 0:
        return 0
    return max(0, min(100, round((1 - idle_delta / total_delta) * 100)))


def mem_percent():
    data = {}
    with open('/proc/meminfo', 'r', encoding='utf-8') as f:
        for line in f:
            key, value = line.split(':', 1)
            data[key] = int(value.strip().split()[0])
    total = data.get('MemTotal', 1)
    available = data.get('MemAvailable', 0)
    used = total - available
    return round(used / total * 100), used / 1024 / 1024, total / 1024 / 1024


def temperatures():
    temps = []
    # hwmon costuma ser melhor para CPU/GPU; thermal_zone é fallback.
    for path in Path('/sys/class/hwmon').glob('hwmon*/temp*_input'):
        try:
            raw = int(path.read_text().strip()) / 1000
            if raw <= 0 or raw > 130:
                continue
            label_path = path.with_name(path.name.replace('_input', '_label'))
            chip_name = path.parent.joinpath('name')
            label = label_path.read_text().strip() if label_path.exists() else chip_name.read_text().strip() if chip_name.exists() else path.parent.name
            temps.append((label, raw))
        except Exception:
            pass
    if not temps:
        for path in Path('/sys/class/thermal').glob('thermal_zone*/temp'):
            try:
                raw = int(path.read_text().strip()) / 1000
                if raw <= 0 or raw > 130:
                    continue
                type_path = path.parent / 'type'
                label = type_path.read_text().strip() if type_path.exists() else path.parent.name
                temps.append((label, raw))
            except Exception:
                pass
    temps.sort(key=lambda item: item[1], reverse=True)
    return temps


def clipboard_count():
    try:
        out = subprocess.check_output(['cliphist', 'list'], text=True, timeout=0.8, stderr=subprocess.DEVNULL)
        return len([line for line in out.splitlines() if line.strip()])
    except Exception:
        return 0


def top_processes(sort_key):
    try:
        out = subprocess.check_output(
            ['ps', '-eo', 'comm,pcpu,pmem', f'--sort=-{sort_key}'],
            text=True,
            timeout=0.8,
            stderr=subprocess.DEVNULL,
        )
        return '\n'.join(out.splitlines()[1:6])
    except Exception:
        return 'indisponível'


def main():
    cpu = cpu_percent()
    mem, used_gib, total_gib = mem_percent()
    temps = temperatures()
    temp_max = round(temps[0][1]) if temps else 0
    clip = clipboard_count()

    classes = ['panel']
    if cpu >= 90 or mem >= 90 or temp_max >= 85:
        classes.append('critical')
    elif cpu >= 70 or mem >= 75 or temp_max >= 75:
        classes.append('warning')
    else:
        classes.append('normal')

    temp_lines = '\n'.join(f'{name}: {value:.0f}°C' for name, value in temps[:6]) or 'Temperatura: indisponível'
    tooltip = (
        f' CPU: {cpu}%\n'
        f' Memória: {mem}%  ({used_gib:.1f}/{total_gib:.1f} GiB)\n'
        f' Temperaturas:\n{temp_lines}\n'
        f' Clipboard: {clip} itens\n\n'
        f'Top CPU:\n{top_processes("pcpu")}\n\n'
        f'Top RAM:\n{top_processes("pmem")}\n\n'
        f'Clique: painel ao vivo   |   Clique direito: clipboard'
    )

    print(json.dumps({
        'text': f' {cpu}%   {mem}%   {temp_max}°   {clip}',
        'tooltip': tooltip,
        'class': classes,
        'percentage': max(cpu, mem, temp_max),
    }))


if __name__ == '__main__':
    main()
