#!/usr/bin/env bash
# Cambia a la siguiente salida de audio (rota entre todas) y avisa con una notificación.
# Lo usa el clic derecho del módulo de volumen en waybar.
mapfile -t sinks < <(wpctl status | sed -n '/^Audio/,/^Video/p' | sed -n '/Sinks:/,/Sources:/p' \
  | grep -oE '^\s*│\s+\*?\s*[0-9]+\. .*' | sed -E 's/\s*\[vol:.*//; s/^\s*│\s+//')
(( ${#sinks[@]} )) || exit 1

actual=-1
for i in "${!sinks[@]}"; do [[ ${sinks[$i]} == \** ]] && actual=$i; done
sig=$(( (actual + 1) % ${#sinks[@]} ))
linea=${sinks[$sig]#\* }
id=${linea%%.*}; id=${id// /}
nombre=${linea#*. }

wpctl set-default "$id"
case "$nombre" in
  *Razer*)  corto="Audífonos Razer" ;;
  *HDMI*)   corto="Monitor (HDMI)" ;;
  *Analog*) corto="Bocinas" ;;
  *)        corto="$nombre" ;;
esac
notify-send -t 1500 -h string:x-canonical-private-synchronous:audio-salida "Salida de audio" "$corto"
