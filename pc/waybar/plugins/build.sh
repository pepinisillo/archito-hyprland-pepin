#!/usr/bin/env bash
# Compila los plugins CFFI de waybar (necesita gcc y gtk3).
set -euo pipefail
cd "$(dirname "$0")"
gcc -shared -fPIC -O2 -Wall -o barra-stats.so barra-stats.c $(pkg-config --cflags --libs gtk+-3.0)
echo "barra-stats.so listo"
