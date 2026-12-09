#!/usr/bin/env bash
# Wi‑Fi para waybar (plugin barra-stats.so).
#   sin argumento → línea 1: ruta del PNG, línea 2: texto de la lista
#   menu          → menú de redes con rofi (conectar / activar / desactivar)
TEMA="$HOME/.config/rofi/hypr-purple.rasi"
ROFI_NAME="wifi-menu"

menu() {
  if pgrep -f "rofi.*-name[[:space:]]*$ROFI_NAME" >/dev/null; then
    pkill -f "rofi.*-name[[:space:]]*$ROFI_NAME"; exit 0
  fi
  rofi_() { rofi -dmenu -i -name "$ROFI_NAME" -theme "$TEMA" "$@"; }

  if [[ $(nmcli radio wifi) != enabled ]]; then
    [[ $(printf 'Activar Wi‑Fi\n' | rofi_ -p wifi) ]] && nmcli radio wifi on
    exit 0
  fi

  notify-send -t 1500 "Wi‑Fi" "Buscando redes…" 2>/dev/null
  # IN-USE:SIGNAL:SECURITY:SSID (sin repetidos, la de mejor señal primero)
  redes=$(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan yes 2>/dev/null |
          awk -F: '$4 != "" && !visto[$4]++')
  opciones=$( { echo "Desactivar Wi‑Fi"
    while IFS=: read -r uso senal seg ssid; do
      marca=" "; [[ $uso == "*" ]] && marca="●"
      candado=""; [[ -n $seg && $seg != "--" ]] && candado="  🔒"
      printf '%s %3s%%  %s%s\n' "$marca" "$senal" "$ssid" "$candado"
    done <<<"$redes"; } )
  elegida=$(rofi_ -p wifi <<<"$opciones") || exit 0
  [[ -z $elegida ]] && exit 0
  if [[ $elegida == "Desactivar Wi‑Fi" ]]; then nmcli radio wifi off; exit 0; fi

  ssid=$(sed -E 's/^. +[0-9]+%  //; s/  🔒$//' <<<"$elegida")
  if nmcli -t -f NAME connection show | grep -Fxq "$ssid"; then
    salida=$(nmcli connection up id "$ssid" 2>&1)
  elif [[ $elegida == *"🔒" ]]; then
    clave=$(rofi_ -password -p "clave de $ssid" </dev/null) || exit 0
    salida=$(nmcli dev wifi connect "$ssid" password "$clave" 2>&1)
  else
    salida=$(nmcli dev wifi connect "$ssid" 2>&1)
  fi
  if [[ $? -eq 0 ]]; then notify-send "Wi‑Fi" "Conectado a $ssid"
  else notify-send -u critical "Wi‑Fi" "No se pudo conectar a $ssid\n${salida##*Error: }"; fi
  pkill -RTMIN+8 waybar 2>/dev/null
  exit 0
}
[[ $1 == menu ]] && menu

# --- Estado para la barra ---
if [[ $(nmcli radio wifi 2>/dev/null) != enabled ]]; then
  nivel=off; txt="Wi‑Fi apagado · clic para activar"
else
  IFS=: read -r senal ssid < <(nmcli -t -f IN-USE,SIGNAL,SSID dev wifi list --rescan no 2>/dev/null |
                               awk -F: '$1=="*"{print $2":"$3; exit}')
  if [[ -z $ssid ]]; then
    nivel=0; txt="Sin conexión · clic para ver redes"
  else
    if   (( senal >= 70 )); then nivel=3
    elif (( senal >= 40 )); then nivel=2
    else                         nivel=1
    fi
    dev=$(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2=="wifi"{print $1; exit}')
    ip=$(nmcli -g IP4.ADDRESS dev show "$dev" 2>/dev/null | head -1)
    ssid_xml=$(sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<<"$ssid")
    txt="$ssid_xml · señal $senal%${ip:+ · ${ip%/*}}"
  fi
fi

CACHE="${XDG_RUNTIME_DIR:-/tmp}/waybar-wifi"
mkdir -p "$CACHE"
png="$CACHE/wifi-$nivel.png"
if [[ ! -f $png ]]; then
  on="#ede4f5"; off="#4a3a5a"
  c1=$off c2=$off c3=$off; extra=""
  case $nivel in
    3) c1=$on c2=$on c3=$on ;; 2) c1=$on c2=$on ;; 1) c1=$on ;;
    off) extra='<path d="M10 10 L54 54" stroke="#8a7a9a" stroke-width="6" stroke-linecap="round"/>' ;;
  esac
  punto=$on; [[ $nivel == 0 || $nivel == off ]] && punto="#8a7a9a"
  rsvg-convert -w 64 -h 64 -o "$png" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none" stroke-width="6" stroke-linecap="round">
  <path d="M6 24 A37 37 0 0 1 58 24" stroke="$c3"/>
  <path d="M15 34 A24 24 0 0 1 49 34" stroke="$c2"/>
  <path d="M24 44 A11 11 0 0 1 40 44" stroke="$c1"/>
  <circle cx="32" cy="52" r="4.5" fill="$punto" stroke="none"/>
  $extra
</svg>
SVG
fi
printf '%s\n%s\n' "$png" "$txt"
