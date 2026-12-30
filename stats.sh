#!/usr/bin/env bash
# stats.sh [layout]: процесор, пам'ять, диск, мережа, відеокарта, температури й, якщо просили, розкладка.
# Запускається щодві секунди, тому майже все читає сам bash, без дочірніх процесів
shopt -s nullglob
read -r l < /proc/stat; echo "$l"
while read -r k v _; do case $k in MemTotal:) t=$v ;; MemAvailable:) echo "$t $v"; break ;; esac; done < /proc/meminfo
{ read -r _; read -r _ size used _; } < <(df -P /); echo "$used $size"
# типовий маршрут із найменшою метрикою
i=; best=
while read -r dev dst _ flags _ _ m _; do
    [ "$dst" = 00000000 ] && (( 0x$flags & 1 )) && { [ -z "$best" ] || [ "$m" -lt "$best" ]; } && { i=$dev; best=$m; }
done < /proc/net/route
rx=0; tx=0
[ -n "$i" ] && { read -r rx < "/sys/class/net/$i/statistics/rx_bytes"; read -r tx < "/sys/class/net/$i/statistics/tx_bytes"; } 2>/dev/null
echo "${rx:-0} ${tx:-0} ${i:-none}"
g=; for f in /sys/class/drm/card*/device/gpu_busy_percent; do { read -r g < "$f"; } 2>/dev/null; break; done; echo "${g:-0}"
temp() {
    local h n v
    for h in /sys/class/hwmon/hwmon*; do
        { read -r n < "$h/name"; } 2>/dev/null
        [[ $n =~ $1 ]] && { v=; { read -r v < "$h/temp1_input"; } 2>/dev/null; echo "${v:-0}"; return; }
    done
    echo 0
}
temp 'k10temp|coretemp|zenpower'
temp amdgpu
[ "$1" = layout ] && hyprctl -j devices | python -c 'import json,sys; k=json.load(sys.stdin)["keyboards"]; print(next((x["active_keymap"] for x in k if x.get("main")), "?"))'
exit 0
