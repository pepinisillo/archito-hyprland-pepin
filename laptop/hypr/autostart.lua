hl.on("hyprland.start", function()
    -- Sistema
    hl.exec_cmd("systemctl --user start pipewire wireplumber")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    -- OSD de volumen/brillo
    hl.exec_cmd("swayosd-server")

    -- Portapapeles
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Volumen continuo con 3 dedos arriba/abajo
    hl.exec_cmd("~/.local/bin/scripts/gesto-volumen.py")

    -- Wallpaper
    hl.exec_cmd("~/.local/bin/scripts/hyprpaper-guard.sh")

    -- Variables y sesión
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("systemctl --user start hyprland-session.target")

    -- Barra superior con bandeja del sistema
    hl.exec_cmd("waybar")

    -- Escritorio remoto (VNC) — config en ~/.config/wayvnc/config
    hl.exec_cmd("wayvnc")
end)

hl.on("hyprland.shutdown", function()
    hl.exec_cmd("systemctl --user stop hyprland-session.target")
end)
