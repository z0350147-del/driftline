#!/usr/bin/env bash
# sddm.sh on | off | status [sudo]: вікно входу Driftline для SDDM. Вигляд (шпалера, кольори, фото) береться з панелі, тому «on» ще раз його оновлює.
# Чужу тему не стирає: наш файл лише перекриває її назву, а «off» повертає все, як було
d=$(dirname "$(dirname "$(realpath "$0")")"); to=/usr/share/sddm/themes/driftline conf=/etc/sddm.conf.d/zz-driftline.conf
root() { if [ "$by" = sudo ]; then sudo -n "$@"; else pkexec "$@"; fi; }
by=${2:-}
case "$1" in
    status) command -v sddm > /dev/null || { echo none; exit; }
        [ -f $to/Main.qml ] && [ -f $conf ] && echo on || echo off ;;
    on)
        command -v sddm > /dev/null || { echo "no sddm"; exit 1; }
        # тема написана для Qt 6
        command -v sddm-greeter-qt6 > /dev/null || { echo "old sddm"; exit 1; }
        t=$(mktemp -d) || exit; trap 'rm -rf "$t"' EXIT
        mkdir "$t/fonts" && cp "$d"/sddm/* "$t"/ && cp "$d"/assets/fonts/{Unbounded,Onest-Regular,Onest-Bold}.ttf "$t/fonts"/ || exit
        python3 -B - "$d/settings.json" "$t" "$USER" << 'P' || exit
import json, os, re, subprocess, sys
src, to, user = sys.argv[1:]
try: c = json.load(open(src))
except (OSError, ValueError): c = {}
hx = lambda v, e: "#" + v.lstrip("#")[-6:] if re.fullmatch(r"#?[0-9a-fA-F]{6,8}", str(v)) else e
def shrink(a, name, *how):
    return bool(a) and os.path.isfile(a) and subprocess.run(["magick", a + "[0]", "-auto-orient", *how, os.path.join(to, name)], stderr=subprocess.DEVNULL).returncode == 0
wall = shrink(c.get("lockWall") or c.get("wallpaper"), "wall.jpg", "-resize", "3840x2400>", "-quality", "90")
face = next((True for f in (c.get("avatar"), os.path.expanduser("~/.face.icon"), os.path.expanduser("~/.face")) if shrink(f, "face.png", "-resize", "256x256^", "-gravity", "center", "-extent", "256x256")), False)
num = lambda k, e: c[k] if isinstance(c.get(k), (int, float)) and 0 <= c[k] <= 1 else e
with open(os.path.join(to, "theme.conf"), "w") as f:
    f.write("[General]\naccent=%s\naccent2=%s\nbackground=%s\nwall=%s\nblur=%s\ndim=%s\nclock=24\nfaceOf=%s\nlang=%s\n" % (hx(c.get("color1"), "#d3b0ff"), hx(c.get("color2"), "#8fc7ff"), hx(c.get("background"), "#140f24"),
        "wall.jpg" if wall else "", num("lockBlur", 0.5), num("lockDim", 1), user if face else "", c.get("lang") if c.get("lang") in ("uk", "en", "de", "es", "pl") else ""))
P
        root sh -c 'set -e; rm -rf "$2.new"; mkdir -p "$2.new/fonts" "${3%/*}"
            for f in "$1"/* "$1"/fonts/*; do [ -f "$f" ] && [ ! -L "$f" ] && install -m 644 "$f" "$2.new/${f#"$1"/}"; done
            chmod 755 "$2.new" "$2.new/fonts"; rm -rf "$2"; mv "$2.new" "$2"
            printf "[Theme]\nCurrent=driftline\n" > "$3"; chmod 644 "$3"
            # цей файл важливіший за наш: стару назву теми лишаємо поруч
            [ ! -f /etc/sddm.conf ] || sed -i "s/^[[:space:]]*Current[[:space:]]*=/#driftline# Current=/" /etc/sddm.conf' sh "$t" $to $conf || { echo "no root"; exit 1; } ;;
    off)
        root sh -c 'rm -f "$2"; rm -rf "$1"; [ ! -f /etc/sddm.conf ] || sed -i "s/^#driftline# Current=/Current=/" /etc/sddm.conf' sh $to $conf || { echo "no root"; exit 1; } ;;
esac
