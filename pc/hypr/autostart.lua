hl.on("hyprland.start", function()
    -- Sistema
    hl.exec_cmd("systemctl --user start pipewire wireplumber")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    -- OSD de volumen/brillo
    hl.exec_cmd("swayosd-server")

    -- Portapapeles
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Wallpaper
    hl.exec_cmd("~/.local/bin/scripts/hyprpaper-guard.sh")

    -- Variables y sesión
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("systemctl --user start hyprland-session.target")

    -- Barra del tema activo (waybar o el shell propio del tema)
    hl.exec_cmd("~/.config/temas/barra.sh")
end)

hl.on("hyprland.shutdown", function()
    hl.exec_cmd("systemctl --user stop hyprland-session.target")
end)
