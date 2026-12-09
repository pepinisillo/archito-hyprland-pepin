#!/usr/bin/env bash
# Icono de volumen para waybar (plugin barra-stats.so).
#   sin argumento → línea 1: ruta del PNG, línea 2: texto de la lista
#   subir | bajar | mute → cambia el volumen
SINK=@DEFAULT_AUDIO_SINK@
case "$1" in
  subir) exec wpctl set-volume -l 1.0 "$SINK" 5%+ ;;
  bajar) exec wpctl set-volume "$SINK" 5%- ;;
  mute)  exec wpctl set-mute "$SINK" toggle ;;
esac

read -r _ vol mute < <(wpctl get-volume "$SINK" 2>/dev/null)
[[ -z $vol ]] && { echo; echo "Sin audio"; exit 0; }
pct=$(awk -v v="$vol" 'BEGIN { printf "%d", v * 100 + 0.5 }')

if   [[ -n $mute ]];  then nivel=mute
elif (( pct == 0 ));  then nivel=0
elif (( pct < 34 ));  then nivel=1
elif (( pct < 67 ));  then nivel=2
else                       nivel=3
fi

CACHE="${XDG_RUNTIME_DIR:-/tmp}/waybar-volumen"
mkdir -p "$CACHE"
png="$CACHE/vol-$nivel.png"
if [[ ! -f $png ]]; then
  fg="#ede4f5"; [[ $nivel == mute ]] && fg="#8a7a9a"
  ondas=""
  (( ${nivel/mute/0} >= 1 )) && ondas+='<path d="M40 25 Q45 32 40 39"/>'
  (( ${nivel/mute/0} >= 2 )) && ondas+='<path d="M46 19 Q55 32 46 45"/>'
  (( ${nivel/mute/0} >= 3 )) && ondas+='<path d="M52 13 Q65 32 52 51"/>'
  [[ $nivel == mute ]] && ondas='<path d="M42 24 L56 40 M56 24 L42 40"/>'
  rsvg-convert -w 64 -h 64 -o "$png" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <path d="M6 24 H16 L30 12 V52 L16 40 H6 Z" fill="$fg" stroke="$fg" stroke-width="3" stroke-linejoin="round"/>
  <g fill="none" stroke="$fg" stroke-width="5" stroke-linecap="round">$ondas</g>
</svg>
SVG
fi

if [[ -n $mute ]]; then txt="Volumen $pct% · silenciado"; else txt="Volumen $pct%"; fi
printf '%s\n%s\n' "$png" "$txt"
