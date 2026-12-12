-- Config de Hyprland (PC de escritorio) — traducida de los .conf a Lua (Hyprland 0.57+)
-- Los .conf viejos quedaron en ~/.config/hypr/legacy-conf/
-- El tema activo (~/.config/temas/actual) aporta hypr.lua (colores) y hypr-extra.lua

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
    },
})
