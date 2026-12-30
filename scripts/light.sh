#!/usr/bin/env bash
# light.sh get               яскравість екрана ноутбука, у форматі ddcutil: «VCP 10 C зараз найбільше назва»
# light.sh set назва число   змінити; права дає logind, тому пароль і зайві пакети не потрібні
root=${DRIFT_LIGHT:-/sys/class/backlight}
if [ "$1" = set ]; then
    [[ $2 =~ ^[A-Za-z0-9_:.-]+$ && $3 =~ ^[0-9]+$ ]] || exit 1
    busctl call org.freedesktop.login1 /org/freedesktop/login1/session/auto org.freedesktop.login1.Session SetBrightness ssu backlight "$2" "$3" > /dev/null 2>&1 ||
        echo "$3" > "$root/$2/brightness"
    exit
fi
# ядро радить: спершу firmware, тоді platform, тоді raw
for kind in firmware platform raw; do for d in "$root"/*; do
    { read -r t < "$d/type"; read -r max < "$d/max_brightness"; read -r now < "$d/brightness"; } 2> /dev/null || continue
    [ "$t" = $kind ] && [ "$max" -gt 0 ] && { echo "VCP 10 C $now $max ${d##*/}"; exit; }
done; done
exit 1
