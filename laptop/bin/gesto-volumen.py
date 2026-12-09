#!/usr/bin/env python3
"""Volumen con 3 dedos arriba/abajo, proporcional al tamaño del touchpad.

Deslizar todo el alto del touchpad = de 0% a 100% de volumen.
El volumen sigue a los dedos en tiempo real (OSD de swayosd).
Lee los gestos con `libinput debug-events` (requiere el grupo `input`).
Los swipes horizontales se ignoran (son para cambiar de workspace).
"""
import re
import subprocess
import time

DEDOS = 3
# Unidades de libinput que equivalen a deslizar todo el alto del touchpad (0% -> 100%).
# Calibrado con swipes reales: un swipe largo de 3 dedos mide ~430 unidades.
# Más bajo = más sensible (menos recorrido para llegar al máximo).
RANGO = 420.0
BLOQUEO = 40.0                 # movimiento mínimo (unidades) antes de decidir vertical/horizontal
INTERVALO_MIN = 0.025          # s entre actualizaciones del OSD

PATRON = re.compile(
    r"GESTURE_SWIPE_(BEGIN|UPDATE|END)\s+(?:\d+\s+)?\+[\d.]+s\s+(\d+)"
    r"(?:\s+-?[\d.]+/\s*-?[\d.]+\s+\(\s*(-?[\d.]+)/\s*(-?[\d.]+)\s+unaccelerated\))?"
)


def volumen_actual():
    try:
        out = subprocess.run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"],
                             capture_output=True, text=True, timeout=1).stdout
        return float(out.split()[1]) * 100
    except Exception:
        return 50.0


def mostrar(objetivo, mostrado):
    diff = round(objetivo) - mostrado
    if diff:
        subprocess.Popen(
            ["swayosd-client", "--output-volume", f"{'+' if diff > 0 else '-'}{abs(diff)}"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
    return mostrado + diff


def main():
    proc = subprocess.Popen(
        ["stdbuf", "-oL", "libinput", "debug-events"],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1,
    )
    activo, modo = False, None
    tx = ty = 0.0
    inicio = objetivo = 0.0
    mostrado = 0
    ultimo = 0.0

    for linea in proc.stdout:
        m = PATRON.search(linea)
        if not m:
            continue
        fase, dedos = m.group(1), int(m.group(2))
        if dedos != DEDOS:
            activo = False
            continue

        if fase == "BEGIN":
            activo, modo = True, None
            tx = ty = 0.0
        elif fase == "UPDATE" and activo and m.group(3) is not None:
            dx, dy = float(m.group(3)), float(m.group(4))
            tx += dx
            ty += dy
            if modo is None:
                if abs(tx) + abs(ty) < BLOQUEO:
                    continue
                modo = "v" if abs(ty) > abs(tx) else "h"
                if modo == "v":
                    inicio = volumen_actual()
                    mostrado = round(inicio)
            if modo != "v":
                continue
            # dedos hacia arriba (dy negativo) = subir; todo el recorrido = 100%
            objetivo = min(100.0, max(0.0, inicio - ty / RANGO * 100))
            ahora = time.monotonic()
            if ahora - ultimo >= INTERVALO_MIN:
                mostrado = mostrar(objetivo, mostrado)
                ultimo = ahora
        elif fase == "END":
            if activo and modo == "v":
                mostrar(objetivo, mostrado)
            activo = False


if __name__ == "__main__":
    while True:  # si libinput se cae (p. ej. al suspender), se reinicia
        try:
            main()
        except Exception:
            pass
        time.sleep(1)
