#!/usr/bin/env python3
import json
import subprocess

try:
    out = subprocess.check_output(['cliphist', 'list'], text=True, timeout=0.8, stderr=subprocess.DEVNULL)
    lines = [line for line in out.splitlines() if line.strip()]
    count = len(lines)
    preview = '\n'.join(line[:90] for line in lines[:8]) or 'Histórico vazio'
    cls = 'filled' if count else 'empty'
except Exception:
    count = 0
    preview = 'cliphist indisponível. Instale: sudo pacman -S cliphist wl-clipboard'
    cls = 'missing'

print(json.dumps({
    'text': f' {count}',
    'tooltip': preview + '\n\nClique para escolher; Shift+Super+W limpa tudo.',
    'class': cls,
}))
