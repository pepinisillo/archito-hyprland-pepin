#!/usr/bin/env bash
# Aplica a las apps lo que trae el tema activo (~/.config/temas/actual):
#   apps     → tema GTK, esquema claro/oscuro y cursor
#   gtk.css  → colores de apps GTK3/GTK4 (enlazado, sigue solo al tema activo)
#   qt-colores.conf → paleta de apps Qt (qt6ct)
#   btop.theme      → colores de btop (enlazado como el tema "tema")
#   prompt.sh       → el prompt de bash lo recarga solo cada terminal (ver ~/.bashrc)
T="$HOME/.config/temas"; A="$T/actual"
GTK_TEMA=Adwaita; ESQUEMA=default; CURSOR=default; CURSOR_TAM=24; KDE_ESQUEMA=
[[ -f "$A/apps" ]] && source "$A/apps"

# GTK
for v in 3.0 4.0; do
    mkdir -p "$HOME/.config/gtk-$v"
    ln -sfn "$A/gtk.css" "$HOME/.config/gtk-$v/gtk.css"
done
gsettings set org.gnome.desktop.interface gtk-theme "$GTK_TEMA"
gsettings set org.gnome.desktop.interface color-scheme "$ESQUEMA"
gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR"
gsettings set org.gnome.desktop.interface cursor-size "$CURSOR_TAM"

# Cursor (en caliente, y para las apps nuevas)
hyprctl setcursor "$CURSOR" "$CURSOR_TAM" >/dev/null 2>&1

# Qt (qt6ct)
Q="$HOME/.config/qt6ct/qt6ct.conf"
mkdir -p "$(dirname "$Q")"; touch "$Q"
python3 - "$Q" "$A/qt-colores.conf" <<'P'
import sys, os, re
q, col = sys.argv[1], sys.argv[2]
s = open(q).read()
s = re.sub(r"\n?\[Appearance\][^\[]*", "\n", s).rstrip("\n") + "\n"
if os.path.exists(col):
    s += f"\n[Appearance]\ncolor_scheme_path={col}\ncustom_palette=true\nstyle=Fusion\n"
else:
    s += "\n[Appearance]\ncustom_palette=false\n"
open(q, "w").write(s)
P

# Apps KDE (Dolphin, etc.): usan los colores de kdeglobals, no los de qt6ct
mkdir -p "$HOME/.local/share/color-schemes"
python3 - "$HOME/.config/kdeglobals" "$A/kde.colors" <<'P'
import sys, os, configparser
dest, esquema = sys.argv[1], sys.argv[2]
def nuevo():
    c = configparser.ConfigParser(interpolation=None, strict=False); c.optionxform = str; return c
k = nuevo()
if os.path.exists(dest): k.read(dest)
# quitar los colores del tema anterior
for sec in list(k.sections()):
    if sec.startswith(("Colors:", "ColorEffects:")) or sec == "WM": k.remove_section(sec)
if k.has_section("General"):
    for clave in ("ColorScheme", "Name"): k.remove_option("General", clave)
if os.path.exists(esquema):
    e = nuevo(); e.read(esquema)
    for sec in e.sections():
        if sec.startswith(("Colors:", "ColorEffects:")) or sec == "WM":
            k[sec] = dict(e[sec])
    if not k.has_section("General"): k.add_section("General")
    k["General"]["ColorScheme"] = "Seraph"
    os.makedirs(os.path.expanduser("~/.local/share/color-schemes"), exist_ok=True)
    open(os.path.expanduser("~/.local/share/color-schemes/Seraph.colors"), "w").write(open(esquema).read())
with open(dest, "w") as f: k.write(f, space_around_delimiters=False)
P

# Dolphin guarda su propio esquema de color (Settings → Color Scheme) y pisa a kdeglobals
if [[ -n "$KDE_ESQUEMA" ]]; then
    kwriteconfig6 --file dolphinrc --group UiSettings --key ColorScheme "$KDE_ESQUEMA"
fi

# btop
mkdir -p "$HOME/.config/btop/themes"
B="$HOME/.config/btop/btop.conf"
if [[ -f "$A/btop.theme" ]]; then
    ln -sfn "$A/btop.theme" "$HOME/.config/btop/themes/tema.theme"
    tema_btop=tema
else
    rm -f "$HOME/.config/btop/themes/tema.theme"; tema_btop=Default
fi
if [[ -f "$B" ]] && grep -q '^color_theme' "$B"; then
    sed -i "s|^color_theme = .*|color_theme = \"$tema_btop\"|; s|^theme_background = .*|theme_background = False|" "$B"
else
    printf 'color_theme = "%s"\ntheme_background = False\n' "$tema_btop" >> "$B"
fi
exit 0
