#!/usr/bin/env bash
# sddm.sh on | off | status [sudo]: вікно входу Driftline для SDDM. Вигляд (шпалера, кольори, фото) береться з панелі, тому «on» ще раз його оновлює.
# Чужу тему не стирає: наш файл лише перекриває її назву, а «off» повертає все, як було
d=$(dirname "$(dirname "$(realpath "$0")")"); to=/usr/share/sddm/themes/driftline conf=/etc/sddm.conf.d/zz-driftline.conf
root() { if [ "$by" = sudo ]; then sudo -n "$@"; else pkexec "$@"; fi; }
by=${2:-}
# plan ТЕКА: готує вигляд із налаштувань панелі; без теки лише друкує його відбиток
plan() { python3 -B - "$d/settings.json" "$USER" "$@" << 'P'
import hashlib, json, os, re, subprocess, sys
src, user, to = *sys.argv[1:3], (sys.argv[3:] or [None])[0]
try: c = json.load(open(src))
except (OSError, ValueError): c = {}
hx = lambda v, e: "#" + v.lstrip("#")[-6:] if re.fullmatch(r"#?[0-9a-fA-F]{6,8}", str(v)) else e
num = lambda k, e: c[k] if isinstance(c.get(k), (int, float)) and 0 <= c[k] <= 1 else e
def shrink(a, name, *how):
    return bool(a) and os.path.isfile(a) and subprocess.run(["magick", a + "[0]", "-auto-orient", *how, os.path.join(to, name)], stderr=subprocess.DEVNULL).returncode == 0
def mark(a):
    try: f = os.stat(a); return [os.path.realpath(a), f.st_size, f.st_mtime_ns]
    except (OSError, TypeError, ValueError): return None
wall, faces = c.get("lockWall") or c.get("wallpaper"), [c.get("avatar"), os.path.expanduser("~/.face.icon"), os.path.expanduser("~/.face")]
back = hx(c.get("background"), "#140f24"); parts = [int(back[i:i + 2], 16) for i in (1, 3, 5)]
look = {"accent": hx(c.get("color1"), "#d3b0ff"), "accent2": hx(c.get("color2"), "#8fc7ff"), "background": back, "blur": num("lockBlur", 0.5), "dim": num("lockDim", 1),
    "light": int(max(parts) + min(parts) > 255), "clock": 24, "lang": c.get("lang") if c.get("lang") in ("uk", "en", "de", "es", "pl") else ""}
stamp = hashlib.sha1(json.dumps([look, mark(wall), [mark(f) for f in faces], user]).encode()).hexdigest()
if not to: print(stamp); sys.exit()
look["wall"] = "wall.jpg" if shrink(wall, "wall.jpg", "-resize", "3840x2400>", "-quality", "90") else ""
look["faceOf"] = user if any(shrink(f, "face.png", "-resize", "256x256^", "-gravity", "center", "-extent", "256x256") for f in faces) else ""
with open(os.path.join(to, "theme.conf"), "w") as f: f.write("[General]\n" + "".join("%s=%s\n" % o for o in look.items()) + "from=%s\n" % stamp)
P
}
case "$1" in
    status) command -v sddm > /dev/null || { echo none; exit; }
        [ -f $to/Main.qml ] && [ -f $conf ] || { echo off; exit; }
        # після оновлення Driftline у системі ще стоїть стара тема: про це треба сказати
        for f in "$d"/sddm/*.qml; do cmp -s "$f" "$to/${f##*/}" || { echo old; exit; }; done
        # а ще могли змінитись шпалера, кольори чи фото
        was=$(sed -n 's/^from=//p' $to/theme.conf); [ -n "$was" ] || { echo old; exit; }
        [ "$was" = "$(plan)" ] && echo on || echo stale ;;
    on)
        command -v sddm > /dev/null || { echo "no sddm"; exit 1; }
        # тема написана для Qt 6
        command -v sddm-greeter-qt6 > /dev/null || { echo "old sddm"; exit 1; }
        t=$(mktemp -d) || exit; trap 'rm -rf "$t"' EXIT
        mkdir "$t/fonts" && cp "$d"/sddm/* "$d"/shaders/veil.frag.qsb "$t"/ && cp "$d"/assets/fonts/{Unbounded,Onest-Regular,Onest-Bold}.ttf "$t/fonts"/ || exit
        plan "$t" || exit
        # пробний запуск без екрана: тема, якій бракує частини Qt, лишила б людину із запасним вікном SDDM
        # відповідь є за частку секунди, далі не чекаємо
        lack=
        while IFS= read -r l; do case "$l" in *'" is not installed'*) lack=${l#*module \"}; lack=${lack%%\"*}; break ;; *"Adding view"*) break ;; esac
        done < <(XDG_CONFIG_HOME="$t/try" QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software exec timeout 3 sddm-greeter-qt6 --test-mode --theme "$t" 2>&1)
        kill $! 2> /dev/null
        [ -z "$lack" ] || { echo "no qt: $lack"; exit 1; }
        root sh -c 'set -e; rm -rf "$2.new"; mkdir -p "$2.new/fonts" "${3%/*}"
            for f in "$1"/* "$1"/fonts/*; do [ -f "$f" ] && [ ! -L "$f" ] && install -m 644 "$f" "$2.new/${f#"$1"/}"; done
            chmod 755 "$2.new" "$2.new/fonts"; rm -rf "$2"; mv "$2.new" "$2"
            printf "[Theme]\nCurrent=driftline\n" > "$3"; chmod 644 "$3"
            # цей файл важливіший за наш: стару назву теми лишаємо поруч
            [ ! -f /etc/sddm.conf ] || sed -i "s/^[[:space:]]*Current[[:space:]]*=/#driftline# Current=/" /etc/sddm.conf' sh "$t" $to $conf || { echo "no root"; exit 1; } ;;
    off)
        root sh -c 'rm -f "$2" /var/lib/sddm/.config/driftline-login.ini; rm -rf "$1"; [ ! -f /etc/sddm.conf ] || sed -i "s/^#driftline# Current=/Current=/" /etc/sddm.conf' sh $to $conf || { echo "no root"; exit 1; } ;;
esac
