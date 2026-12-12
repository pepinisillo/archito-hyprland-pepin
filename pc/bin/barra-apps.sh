#!/usr/bin/env bash
# Botones de apps para waybar: icono a color si está activa, gris si no.
#   barra-apps.sh <app> status → icono + tooltip (lo lee waybar)
#   barra-apps.sh <app> open   → activa/abre (o muestra la ventana si ya corre)
#   barra-apps.sh <app> close  → desactiva/cierra por completo
# Apps: rquickshare, bluetooth, discord, steam, spotify
ICONS="$HOME/.config/waybar/icons"
SOCK="$XDG_RUNTIME_DIR/rquickshare-bus"
APP="${1:?falta app}"; ACTION="${2:-status}"

refresh() { pkill -RTMIN+8 waybar 2>/dev/null || true; }
bg() { setsid "$@" >/dev/null 2>&1 & }
wait_gone() { for _ in $(seq 20); do pgrep -x "$1" >/dev/null || return 0; sleep 0.3; done; }

# RQuickShare se lanza por un bus D-Bus filtrado que no deja pasar
# org.kde.StatusNotifierWatcher: así no crea icono de bandeja.
rqs_proxy() {
  if [[ -S "$SOCK" ]] && pgrep -f "^xdg-dbus-proxy .*$SOCK" >/dev/null; then return; fi
  rm -f "$SOCK"
  bg xdg-dbus-proxy "$DBUS_SESSION_BUS_ADDRESS" "$SOCK" --filter \
    --own=org.dev_mandre_rquickshare.SingleInstance \
    --talk=org.freedesktop.Notifications --talk='org.freedesktop.portal.*' \
    --talk=ca.desrt.dconf --talk=org.a11y.Bus --talk='org.gtk.vfs.*'
  for _ in $(seq 20); do [[ -S "$SOCK" ]] && break; sleep 0.05; done
}

is_on() {
  case "$APP" in
    rquickshare) pgrep -x rquickshare >/dev/null ;;
    bluetooth)   bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' ;;
    discord)     pgrep -x Discord >/dev/null ;;
    steam)       pgrep -x steam >/dev/null ;;
    spotify)     pgrep -x spotify >/dev/null ;;
  esac
}

name() { case "$APP" in rquickshare) echo RQuickShare;; bluetooth) echo Bluetooth;; discord) echo Discord;; steam) echo Steam;; spotify) echo Spotify;; esac; }

case "$ACTION" in
  status)
    if is_on; then printf '%s\n%s\n' "$ICONS/$APP-on.png"  "$(name) activo · clic der. para cerrar"
    else           printf '%s\n%s\n' "$ICONS/$APP-off.png" "$(name) apagado · clic izq. para abrir"; fi ;;
  open)
    case "$APP" in
      rquickshare) rqs_proxy
                   DBUS_SESSION_BUS_ADDRESS="unix:path=$SOCK" WEBKIT_DISABLE_DMABUF_RENDERER=1 bg rquickshare ;;
      bluetooth)   bluetoothctl power on >/dev/null; bg blueman-manager ;;
      discord)     bg discord ;;
      steam)       bg steam ;;
      spotify)     bg spotify ;;
    esac
    sleep 1; refresh ;;
  close)
    case "$APP" in
      rquickshare) pkill -x rquickshare; wait_gone rquickshare
                   pkill -f "^xdg-dbus-proxy .*$SOCK"; rm -f "$SOCK" ;;
      bluetooth)   pkill -f '^/usr/bin/python[0-9.]* /usr/bin/blueman-manager'; bluetoothctl power off >/dev/null ;;
      discord)     pkill -x Discord; wait_gone Discord ;;
      steam)       steam -shutdown >/dev/null 2>&1; wait_gone steam ;;
      spotify)     pkill -x spotify; wait_gone spotify ;;
    esac
    refresh ;;
esac
