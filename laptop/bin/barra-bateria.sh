#!/usr/bin/env bash
# Icono de batería para waybar (módulo image): se llena según la carga.
# Imprime la ruta del PNG y el tooltip. Los iconos se generan con rsvg-convert
# y se guardan en caché por porcentaje/estado.
BAT="${BAT:-/sys/class/power_supply/BAT0}"
[[ -d $BAT ]] || exit 0

cap=$(<"$BAT/capacity")
status=$(<"$BAT/status")
(( cap > 100 )) && cap=100

# Color según estado (paleta de style.css)
case "$status" in
  Charging|Full|"Not charging") estado=cargando; color="#bb66ff" ;;
  *)
    if   (( cap <= 15 )); then estado=critica; color="#ff5577"
    elif (( cap <= 30 )); then estado=baja;    color="#f0a050"
    else                       estado=normal;  color="#ede4f5"
    fi ;;
esac

CACHE="${XDG_RUNTIME_DIR:-/tmp}/waybar-bateria"
mkdir -p "$CACHE"
png="$CACHE/bat-$cap-$estado-${status// /}.png"

if [[ ! -f $png ]]; then
  # Cuerpo 52x28 con borde, relleno proporcional (ancho interno 42)
  ancho=$(( cap * 42 / 100 )); (( cap > 0 && ancho < 3 )) && ancho=3
  # Rayo encima cuando está cargando (con contorno oscuro para que se lea)
  rayo=""
  [[ $status == Charging ]] && \
    rayo='<path d="M34 8 L18 35 H29 L25 56 L44 27 H33 Z" fill="#ede4f5" stroke="#140e1c" stroke-width="4" stroke-linejoin="round" paint-order="stroke"/>'
  rsvg-convert -w 64 -h 64 -o "$png" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <rect x="3.5" y="17.5" width="51" height="29" rx="5" fill="none" stroke="#ede4f5" stroke-width="5"/>
  <rect x="57" y="26" width="5" height="12" rx="2" fill="#ede4f5"/>
  <rect x="8.5" y="22.5" width="$ancho" height="19" rx="2" fill="$color"/>
  $rayo
</svg>
SVG
fi

# Tooltip: porcentaje y tiempo estimado
leer() { [[ -r $BAT/$1 ]] && echo "$(<"$BAT/$1")"; }
ahora=$(leer energy_now); lleno=$(leer energy_full); watts=$(leer power_now)
tiempo=""
if [[ -n $watts && $watts -gt 0 ]]; then
  case "$status" in
    Discharging) min=$(( ahora * 60 / watts ));             tiempo=" · quedan $((min/60))h $((min%60))m" ;;
    Charging)    min=$(( (lleno - ahora) * 60 / watts ));   tiempo=" · llena en $((min/60))h $((min%60))m" ;;
  esac
fi
case "$status" in
  Charging) txt="cargando" ;; Discharging) txt="con batería" ;;
  Full) txt="llena" ;; *) txt="conectada" ;;
esac

printf '%s\n%s\n' "$png" "Batería $cap% · $txt$tiempo"
