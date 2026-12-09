local mainMod     = "SUPER"
local terminal    = "kitty"
local fileManager = "dolphin"
local scripts     = "~/.local/bin/scripts/"

-- Apps
hl.bind(mainMod .. " + Q",     hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E",     hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + space", hl.dsp.exec_cmd(scripts .. "wofi-toggle.sh"))
hl.bind(mainMod .. " + H",     hl.dsp.exec_cmd(scripts .. "hypr-open-config.sh"))

-- Ventanas
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Foco con flechas
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Workspaces 1-10 y mover ventana a workspace
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Mouse
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

-- Multimedia
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Screenshots
hl.bind("Print", hl.dsp.exec_cmd([[grimblast --notify copysave screen "$HOME/Pictures/full-$(date +%Y%m%d-%H%M%S).png"]]))
hl.bind("SUPER + SHIFT + Print", hl.dsp.exec_cmd([[sh -c 'mkdir -p "$HOME/Pictures" && XDG_CURRENT_DESKTOP=sway QT_QPA_PLATFORM=wayland flameshot gui -r | tee "$HOME/Pictures/area-$(date +%Y%m%d-%H%M%S).png" | wl-copy']]))

-- Portapapeles
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd(scripts .. "cliphist-rofi-toggle.sh"))

-- Glass toggle
hl.bind("SUPER + T", hl.dsp.exec_cmd(scripts .. "glass-toggle.sh"))

-- Cambiar teclado us/es
hl.bind("CTRL + ALT + K", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"))

-- OCR
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("~/ocr-screenshot/ocr.sh"))

-- Laptop: volumen y brillo (OSD de swayosd)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume raise"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume lower"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("swayosd-client --brightness raise"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness lower"), { locked = true, repeating = true })
