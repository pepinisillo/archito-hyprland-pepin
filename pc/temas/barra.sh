#!/usr/bin/env bash
# Lanza la barra del tema activo: si el tema trae shell/ (Quickshell) usa ese,
# si no, waybar. Lo usan el autostart de Hyprland y tema.sh.
T="$HOME/.config/temas"
pkill -x waybar 2>/dev/null
pkill -x qs 2>/dev/null; pkill -x quickshell 2>/dev/null
sleep 0.3
if [[ -f "$T/actual/shell/shell.qml" ]]; then
  # el shell trae sus propias notificaciones: mako suelta el nombre en D-Bus
  # (en los demás temas mako vuelve solo, por activación D-Bus)
  pkill -x mako 2>/dev/null; sleep 0.2
  setsid qs -p "$(readlink -f "$T/actual")/shell" >/dev/null 2>&1 &
else
  setsid waybar >/dev/null 2>&1 &
fi
