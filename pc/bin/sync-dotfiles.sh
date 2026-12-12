#!/usr/bin/env bash
# Sincroniza la config de ESTA máquina a su carpeta del repo (pc/ o laptop/).
# Uso: sync-dotfiles.sh [pc|laptop]   (sin argumento lo detecta solo)
set -euo pipefail

DOTFILES="$HOME/dotfiles"

if [[ ! -d "$DOTFILES/.git" ]]; then
  echo "No existe repo en $DOTFILES"
  exit 1
fi

if ! command -v rsync >/dev/null 2>&1; then
  echo "Falta rsync: sudo pacman -S rsync"
  exit 1
fi

# Detectar máquina
MAQUINA="${1:-}"
if [[ -z "$MAQUINA" ]]; then
  case "$(hostnamectl chassis 2>/dev/null || true)" in
    laptop|convertible) MAQUINA="laptop" ;;
    desktop)            MAQUINA="pc" ;;
  esac
fi
if [[ "$MAQUINA" != "pc" && "$MAQUINA" != "laptop" ]]; then
  echo "No pude detectar la maquina. Usa: $(basename "$0") pc|laptop"
  exit 1
fi

cd "$DOTFILES"
DEST="$DOTFILES/$MAQUINA"

# No mezclar el sync con cambios pendientes fuera de la carpeta de esta máquina
if [[ -n "$(git status --porcelain -- . ":(exclude)$MAQUINA")" ]]; then
  echo "Hay cambios sin commit fuera de $MAQUINA/. Revisalos primero:"
  git status --short -- . ":(exclude)$MAQUINA"
  exit 1
fi

# Traer lo que haya subido la otra máquina
git pull --rebase --autostash

sync_dir() {
  local src="$1" dest="$2"
  if [[ ! -d "$src" ]]; then
    echo "Aviso: no existe $src, se omite."
    return 0
  fi
  mkdir -p "$dest"
  rsync -a --delete --exclude='__pycache__/' "$src/" "$dest/"
}

# Copiar configs
echo "Sincronizando: $MAQUINA"
sync_dir "$HOME/.config/hypr" "$DEST/hypr"
sync_dir "$HOME/.local/bin/scripts" "$DEST/bin"
sync_dir "$HOME/.config/waybar" "$DEST/waybar"
sync_dir "$HOME/.config/mako" "$DEST/mako"
sync_dir "$HOME/.config/rofi" "$DEST/rofi"

# Temas (el tema seraph usa arte con derechos: no se sube)
if [[ -d "$HOME/.config/temas" ]]; then
  mkdir -p "$DEST/temas"
  rsync -a --delete --delete-excluded --exclude='seraph/' --exclude='__pycache__/' "$HOME/.config/temas/" "$DEST/temas/"
fi

# Solo el .desktop de rquickshare, no toda la carpeta
RQUICKSHARE="$HOME/.local/share/applications/rquickshare.desktop"
if [[ -f "$RQUICKSHARE" ]]; then
  mkdir -p "$DEST/applications"
  cp "$RQUICKSHARE" "$DEST/applications/"
fi

# Commit solo de la carpeta de esta máquina
git add -A -- "$MAQUINA"
if ! git diff --cached --quiet -- "$MAQUINA"; then
  git commit -m "sync $MAQUINA $(date '+%Y-%m-%d %H:%M:%S')" -- "$MAQUINA"
fi

# Push también si quedó un commit pendiente de antes
if [[ -n "$(git log '@{u}..' --oneline)" ]]; then
  git push
  echo "Dotfiles de $MAQUINA sincronizados y subidos."
else
  echo "Sin cambios."
fi
