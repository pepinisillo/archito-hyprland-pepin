#!/usr/bin/env bash
# Genera los iconos de waybar de cada tema con sus colores (a partir de _svg/, iconos Lucide).
#   generar-iconos.sh [tema...]   (sin argumentos: todos)
set -euo pipefail
T="$HOME/.config/temas"
temas=("$@"); (( ${#temas[@]} )) || temas=($(find "$T" -mindepth 1 -maxdepth 1 -type d ! -name '_*' -printf '%f\n'))
for t in "${temas[@]}"; do
  source "$T/$t/colores"
  I="$T/$t/icons"; mkdir -p "$I"
  r() { sed "s/currentColor/$2/" "$T/_svg/$1.svg" | rsvg-convert -w 64 -h 64 -o "$I/$3.png"; }
  r activity       "$FG"      sistema
  r clipboard-list "$FG"      portapapeles
  r scan-text      "$FG"      ocr
  r bell-off       "$ACENTO"  dnd-on
  r bell           "$APAGADO" dnd-off
  r bluetooth      "$ENCENDIDO" bluetooth-on
  r bluetooth-off  "$APAGADO" bluetooth-off
  cp "$T"/_comun/icons/*.png "$I/"
  echo "iconos de $t listos"
done
