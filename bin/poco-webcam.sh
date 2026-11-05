#!/usr/bin/env bash
set -Eeuo pipefail

DEVICE="/dev/video10"
CAMERA_ID="0"
CAMERA_SIZE="1920x1080"
BITRATE="20M"

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

for cmd in scrcpy adb; do
    command -v "$cmd" >/dev/null 2>&1 || die "No encuentro '$cmd'. Instálalo antes de continuar."
done

# Comprueba que el teléfono esté conectado y autorizado por ADB.
if ! adb get-state >/dev/null 2>&1; then
    printf '%s\n' \
        "No encuentro un teléfono autorizado por ADB." \
        "Conéctalo por USB, activa Depuración USB y acepta el aviso en Android."
    adb devices -l
    exit 1
fi

# Crea la cámara virtual si todavía no existe.
if [[ ! -e "$DEVICE" ]]; then
    command -v modprobe >/dev/null 2>&1 || die "No encuentro modprobe."
    printf 'Creando cámara virtual en %s...\n' "$DEVICE"
    sudo modprobe v4l2loopback video_nr=10 card_label="Poco F6 Pro" exclusive_caps=1
fi

[[ -e "$DEVICE" ]] || die "No se creó $DEVICE. Comprueba que v4l2loopback esté instalado y que el módulo sea compatible con tu kernel."

if [[ ! -w "$DEVICE" ]]; then
    die "No tienes permiso para escribir en $DEVICE. Comprueba los permisos del grupo video y vuelve a iniciar sesión."
fi

printf 'Iniciando la cámara del celular en %s (rotación 180°)...\n' "$DEVICE"

exec scrcpy \
    --select-usb \
    --video-source=camera \
    --camera-id="$CAMERA_ID" \
    --camera-size="$CAMERA_SIZE" \
    --video-bit-rate="$BITRATE" \
    --capture-orientation=@180 \
    --v4l2-sink="$DEVICE" \
    --no-playback \
    --no-audio
