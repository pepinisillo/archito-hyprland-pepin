#!/usr/bin/env bash
set -euo pipefail

# Si el tema activo trae shell propio (Quickshell), usa su lanzador
SHELL_TEMA="$(readlink -f "$HOME/.config/temas/actual")/shell"
if [[ -f "$SHELL_TEMA/shell.qml" ]] && pgrep -x qs >/dev/null; then
    exec qs -p "$SHELL_TEMA" ipc call seraph lanzador
fi

ROFI_NAME="app-launcher"
THEME="$HOME/.config/temas/actual/rofi.rasi"

if pgrep -f "rofi.*-name[[:space:]]*${ROFI_NAME}" > /dev/null; then
    pkill -f "rofi.*-name[[:space:]]*${ROFI_NAME}" || true
    exit 0
fi

PROMPT="apps"; EXTRA=()
if grep -q "^NOMBRE=Seraph" "$HOME/.config/temas/actual/colores" 2>/dev/null; then PROMPT="⚔"; EXTRA=(-show-icons); fi
rofi -show drun "${EXTRA[@]}" -name "${ROFI_NAME}" -theme "${THEME}" -i -p "${PROMPT}"
