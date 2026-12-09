#!/usr/bin/env bash
set -uo pipefail

# Menú de portapapeles con rofi + cliphist, con PINES.
#   Enter  -> copiar
#   Alt+P  -> fijar / desfijar el elemento seleccionado
#   Alt+D  -> borrar el elemento (del historial o de los pines)
# Los pines viven en ~/.local/share/clip-pins y no se borran con `cliphist wipe`.
# Respaldo del script anterior: cliphist-rofi-toggle.sh.bak

ROFI_NAME="cliphist-clipboard"
PINS="$HOME/.local/share/clip-pins"
PIN_ICON="$HOME/.local/share/icons/clip-pin.svg"
mkdir -p "$PINS"

if pgrep -f "rofi.*-name[[:space:]]*${ROFI_NAME}" > /dev/null; then
  pkill -f "rofi.*-name[[:space:]]*${ROFI_NAME}" || true
  exit 0
fi

preview() { # vista previa de un pin
  if file -b --mime-type "$1" | grep -q '^text/\|empty'; then
    tr '\n\t' '  ' < "$1" | cut -c1-100
  else
    echo "[imagen/binario $(file -b --mime-type "$1")]"
  fi
}

pins_ordenados() { ls -1t "$PINS" 2>/dev/null; }
pin_file() { # P3 -> ruta del 3er pin
  echo "$PINS/$(pins_ordenados | sed -n "${1#P}p")"
}

listar() {
  local n=0
  for f in $(pins_ordenados); do
    n=$((n+1))
    printf 'P%s\t%s\0icon\x1f%s\n' "$n" "$(preview "$PINS/$f")" "$PIN_ICON"
  done
  cliphist list
}

while true; do
  sel=$(listar | rofi -dmenu -i -no-custom -name "$ROFI_NAME" \
          -show-icons -theme-str 'element { children: [ element-text, element-icon ]; } element-text { expand: true; } element-icon { size: 1.1em; }' \
          -mesg "Enter: copiar   Alt+P: fijar/desfijar   Alt+D: borrar" \
          -kb-custom-1 "Alt+p" -kb-custom-2 "Alt+d")
  code=$?
  [ -z "$sel" ] && exit 0
  id=${sel%%$'\t'*}
  es_pin=false; [[ $id =~ ^P[0-9]+$ ]] && { es_pin=true; pf=$(pin_file "$id"); }

  case $code in
    0)  # copiar
        if $es_pin; then wl-copy < "$pf"
        else printf '%s' "$sel" | cliphist decode | wl-copy; fi
        exit 0 ;;
    10) # fijar / desfijar
        if $es_pin; then
          rm -f "$pf"
        else
          tmp=$(mktemp)
          printf '%s' "$sel" | cliphist decode > "$tmp"
          sum=$(md5sum < "$tmp" | cut -c1-12)
          mv "$tmp" "$PINS/$sum"   # mismo contenido = mismo pin, sin duplicados
          touch "$PINS/$sum"
        fi ;;
    11) # borrar
        if $es_pin; then rm -f "$pf"
        else printf '%s' "$sel" | cliphist delete; fi ;;
    *)  exit 0 ;;
  esac
done
