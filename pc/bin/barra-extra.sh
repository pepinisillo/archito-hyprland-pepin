#!/usr/bin/env bash
# Módulos extra de waybar.
#   gpu          → uso y temperatura de la GPU NVIDIA (JSON)
#   updates      → paquetes pendientes de pacman + AUR (JSON; vacío si no hay)
#   update-run   → abre kitty con yay y refresca el contador
#   dnd status   → icono de No molestar (color = activo)
#   dnd toggle   → activa/desactiva No molestar en mako
#   power        → menú de apagado con rofi
ICONS="$HOME/.config/waybar/icons"

case "$1" in
  gpu)
    IFS=', ' read -r use temp < <(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits)
    printf '{"text":"gpu %s%% %s°","tooltip":"NVIDIA · uso %s%% · %s°C"}\n' "$use" "$temp" "$use" "$temp" ;;
  updates)
    repo=$(checkupdates 2>/dev/null | wc -l)
    aur=$(yay -Qua 2>/dev/null | wc -l)
    total=$((repo + aur))
    if (( total > 0 )); then
      printf '{"text":"upd %d","tooltip":"Actualizaciones: %d de repos, %d de AUR · clic para actualizar"}\n' "$total" "$repo" "$aur"
    else
      echo '{"text":""}'
    fi ;;
  update-run)
    kitty --title actualizar -e bash -c 'yay; echo; read -rp "Listo. Enter para cerrar…"'
    pkill -RTMIN+9 waybar ;;
  dnd)
    if [[ "$2" == toggle ]]; then makoctl mode -t do-not-disturb >/dev/null; pkill -RTMIN+8 waybar; exit; fi
    if makoctl mode | grep -qx do-not-disturb; then
      printf '%s\n%s\n' "$ICONS/dnd-on.png" "No molestar activo · clic para desactivar"
    else
      printf '%s\n%s\n' "$ICONS/dnd-off.png" "Notificaciones activas · clic para No molestar"
    fi ;;
  power)
    pkill -x rofi && exit 0
    opcion=$(printf '%s\n' "Apagar" "Reiniciar" "Cerrar sesión" | \
      rofi -dmenu -i -p "sistema" -theme "$HOME/.config/rofi/hypr-purple.rasi" -no-custom)
    case "$opcion" in
      Apagar)          systemctl poweroff ;;
      Reiniciar)       systemctl reboot ;;
      "Cerrar sesión") hyprctl dispatch 'hl.dsp.exit()' ;;
    esac ;;
esac
