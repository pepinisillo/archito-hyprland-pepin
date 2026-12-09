-- Laptop: pantalla interna + cualquier monitor externo automático
-- (En la PC de escritorio era: HDMI-A-1, 1920x1080@180, 0x0, escala 1)
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1 })
hl.monitor({ output = "",      mode = "preferred", position = "auto", scale = 1 })
