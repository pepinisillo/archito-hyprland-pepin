#!/usr/bin/env python3
"""Estadísticas del sistema para el tooltip del icono de actividad en waybar.

Lo llama el plugin barra-stats.so solo mientras el cursor está sobre el icono.
Salida:
  línea 1: ruta del icono
  línea 2: lista en Pango markup (saltos de línea como &#10;)
CPU y red se calculan contra la lectura anterior, guardada en $XDG_RUNTIME_DIR.
"""
import json
import os
import subprocess
import time

ICONO = os.path.expanduser("~/.config/waybar/icons/sistema.png")
ESTADO = f"{os.environ.get('XDG_RUNTIME_DIR', '/tmp')}/barra-stats.json"
TEMP_CPU = "/sys/devices/pci0000:00/0000:00:18.3/hwmon"  # k10temp (AMD)
# Colores del tema activo
_COL = dict(l.strip().split("=", 1) for l in open(os.path.expanduser("~/.config/temas/actual/colores"))
            if "=" in l and not l.lstrip().startswith("#"))
ALTO = _COL.get("ALTO", "#c026d3")
TENUE = _COL.get("TENUE", "#b8a8c8")


def leer(path):
    try:
        with open(path) as f:
            return f.read()
    except OSError:
        return ""


def cpu_tiempos():
    campos = [int(x) for x in leer("/proc/stat").split("\n", 1)[0].split()[1:]]
    return sum(campos), campos[3] + campos[4]


def ram():
    info = {}
    for linea in leer("/proc/meminfo").splitlines():
        k, v = linea.split(":", 1)
        info[k] = int(v.split()[0])
    return (info["MemTotal"] - info["MemAvailable"]) / 1048576, info["MemTotal"] / 1048576


def temp_cpu():
    if os.path.isdir(TEMP_CPU):
        for d in sorted(os.listdir(TEMP_CPU)):
            v = leer(f"{TEMP_CPU}/{d}/temp1_input").strip()
            if v:
                return int(v) / 1000
    return None


def gpu():
    try:
        out = subprocess.run(
            ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total",
             "--format=csv,noheader,nounits"], capture_output=True, text=True, timeout=2).stdout
        uso, temp, mem, memt = [x.strip() for x in out.split(",")]
        return int(uso), int(temp), int(mem) / 1024, int(memt) / 1024
    except Exception:
        return None


def iface():
    for linea in leer("/proc/net/route").splitlines()[1:]:
        p = linea.split()
        if len(p) > 1 and p[1] == "00000000":
            return p[0]
    return None


def velocidad(b):
    for unidad in ("B/s", "KB/s", "MB/s", "GB/s"):
        if b < 1024:
            return f"{b:.0f} {unidad}" if unidad == "B/s" else f"{b:.1f} {unidad}"
        b /= 1024
    return f"{b:.1f} TB/s"


def fila(nombre, valor, alto=False):
    color = ALTO if alto else TENUE
    return f"{nombre:<11}<span foreground='{color}'>{valor:>17}</span>"


def main():
    ahora = time.monotonic()
    total, inactivo = cpu_tiempos()
    dev = iface()
    rx = int(leer(f"/sys/class/net/{dev}/statistics/rx_bytes") or 0) if dev else 0
    tx = int(leer(f"/sys/class/net/{dev}/statistics/tx_bytes") or 0) if dev else 0

    try:
        prev = json.loads(leer(ESTADO))
    except ValueError:
        prev = None
    with open(ESTADO, "w") as f:
        json.dump({"t": ahora, "total": total, "inactivo": inactivo, "rx": rx, "tx": tx}, f)

    # Una lectura vieja daría un promedio de mucho tiempo: mejor esperar a la siguiente
    if prev and not (0 < ahora - prev["t"] < 10):
        prev = None

    filas = []
    if prev:
        dt = total - prev["total"]
        uso = 100 * (dt - (inactivo - prev["inactivo"])) / dt if dt else 0
        filas.append(fila("CPU", f"{uso:.0f}%", uso > 90))
    else:
        filas.append(fila("CPU", "…"))

    usada, tot = ram()
    filas.append(fila("RAM", f"{usada:.1f} / {tot:.0f} GiB", usada / tot > 0.9))

    t = temp_cpu()
    filas.append(fila("Temp. CPU", f"{t:.0f}°C" if t is not None else "—", bool(t and t >= 85)))

    g = gpu()
    if g:
        filas.append(fila("GPU", f"{g[0]}% · {g[1]}°C", g[1] >= 85))
        filas.append(fila("VRAM", f"{g[2]:.1f} / {g[3]:.0f} GiB"))
    else:
        filas.append(fila("GPU", "—"))

    if dev and prev:
        seg = ahora - prev["t"]
        filas.append(fila("Bajada", velocidad((rx - prev["rx"]) / seg)))
        filas.append(fila("Subida", velocidad((tx - prev["tx"]) / seg)))
    elif dev:
        filas.append(fila("Bajada", "…"))
        filas.append(fila("Subida", "…"))
    else:
        filas.append(fila("Red", "sin conexión"))

    print(ICONO)
    print("&#10;".join(filas))


if __name__ == "__main__":
    main()
