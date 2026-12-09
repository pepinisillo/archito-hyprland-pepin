-- Config de Hyprland (archito) — traducida de los .conf originales a Lua (Hyprland 0.57+)
-- Los .conf viejos quedaron en ~/.config/hypr/legacy-conf/

require("monitors")
require("env")
require("autostart")
require("appearance")
require("keybinds")
require("rules")

hl.config({
    input = {
        kb_layout     = "us,es",
        follow_mouse  = 1,
        sensitivity   = 0,
        accel_profile = "flat",

        touchpad = {
            natural_scroll = true, -- scroll de dos dedos invertido (estilo celular)
            tap_to_click   = true, -- tocar = click (1 dedo izq, 2 dedos der, 3 dedos medio)
        },
    },
})

-- Gestos de 3 dedos
-- Izquierda/derecha: cambiar de workspace (sigue al dedo, como en el celular)
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Arriba/abajo: volumen continuo -> lo maneja ~/.local/bin/scripts/gesto-volumen.py (ver autostart.lua)

-- Touchpad: cursor más rápido (con aceleración, el mouse externo sigue flat)
hl.device({
    name          = "synaptics-tm3471-020",
    accel_profile = "adaptive",
    sensitivity   = 0.5,
})
