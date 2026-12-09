#!/bin/bash
# Super+T: alterna la ventana activa entre "vidrio" (opacidad de la config) y sólida.
# Hyprland 0.57+: 'hyprctl setprop' ya no existe; se usa hl.dsp.window.set_prop vía dispatch.
ADDR=$(hyprctl activewindow -j | jq -r '.address')
[ -z "$ADDR" ] || [ "$ADDR" = "null" ] && exit 0
STATE="/tmp/hypr-solid-$ADDR"

setprop() {
    hyprctl dispatch "hl.dsp.window.set_prop({ prop = '$1', value = '$2', window = 'address:$ADDR' })" >/dev/null
}

if [ -f "$STATE" ]; then
    # Quitar override: la ventana vuelve a la opacidad de appearance.lua
    setprop opacity_override 0
    setprop opacity_inactive_override 0
    setprop no_blur 0
    rm "$STATE"
else
    # Modo sólido: opaca y sin blur
    setprop opacity 1.0
    setprop opacity_override 1
    setprop opacity_inactive 1.0
    setprop opacity_inactive_override 1
    setprop no_blur 1
    touch "$STATE"
fi
