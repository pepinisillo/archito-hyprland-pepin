#!/usr/bin/env bash
# Cambia el tema de todo el entorno.
#   tema.sh <nombre>   (morado, seraph, ...)   ·   tema.sh   (muestra el actual)
# Cada tema es una carpeta en ~/.config/temas/ con: colores, hypr.lua, hypr-extra.lua, waybar.css,
# rofi.rasi, kitty.conf, mako.conf, fondo (ruta de la imagen) e icons/.
set -euo pipefail
T="$HOME/.config/temas"
[[ $# -eq 0 ]] && { basename "$(readlink -f "$T/actual")"; exit; }
tema="$1"
[[ -d "$T/$tema" && "$tema" != _* ]] || { echo "No existe el tema '$tema'"; exit 1; }

# Transición propia del tema (si tiene): tapa la pantalla mientras se cambia todo
if [[ -x "$T/$tema/entrada.py" ]]; then
  setsid "$T/$tema/entrada.py" >/dev/null 2>&1 &
  sleep 0.35
fi

ln -sfn "$tema" "$T/actual"

# Notificaciones (mako no tiene include: se copia su config)
cp "$T/$tema/mako.conf" "$HOME/.config/mako/config"
makoctl reload 2>/dev/null || true

# Fondo de pantalla
fondo=$(head -1 "$T/$tema/fondo")
if [[ -f "$fondo" ]]; then
  monitor=$(hyprctl monitors -j | jq -r '.[0].name')
  cat > "$HOME/.config/hypr/hyprpaper.conf" <<CONF
preload = $fondo

wallpaper {
    monitor = $monitor
    path = $fondo
    fit_mode = cover
}

splash = false
CONF
  pkill -x hyprpaper 2>/dev/null || true
  setsid hyprpaper >/dev/null 2>&1 &
fi

# Hyprland (bordes), kitty (colores, recarga con SIGUSR1), barra (waybar o shell propio)
hyprctl reload >/dev/null
pkill -USR1 -x kitty 2>/dev/null || true
"$T/barra.sh"

# Apps: GTK, Qt, cursor y btop (prompt de bash: lo recarga cada terminal sola)
"$T/apps.sh"

source "$T/$tema/colores"
notify-send -t 2000 "Tema" "$NOMBRE"
