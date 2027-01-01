#!/usr/bin/env bash
# stats.sh [quick] [layout]: процесор, пам'ять, диск, мережа, відеокарта, температури й, якщо просили, розкладка.
# Майже все читає сам bash, без дочірніх процесів. quick коротше тримає GPU-вибірку для живого показу.
shopt -s nullglob
quick=0; want_layout=0
for arg; do
    [ "$arg" = quick ] && quick=1
    [ "$arg" = layout ] && want_layout=1
done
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
# відеокарти: на ноутах їх дві, показуємо зайнятішу. Сонну не чіпаємо, щоб не розбудити. -1: карта не каже
g=-1; gt=0
for d in /sys/class/drm/card*/device; do
    [[ $d == *-*/device ]] && continue
    st=; { read -r st < "$d/power/runtime_status"; } 2>/dev/null; [ "$st" = suspended ] && continue
    v=; { read -r v < "$d/vendor"; } 2>/dev/null; b=; t=
    if [ "$v" = 0x10de ]; then
        # nvidia-smi не дав би їй заснути, тому питаємо, лише коли екран працює саме від неї
        o=; { read -r o < "$d/boot_vga"; } 2>/dev/null
        [ "$o" = 1 ] && command -v nvidia-smi >/dev/null && IFS=', ' read -r b t < <(timeout 1 nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null)
        [[ $t =~ ^[0-9]+$ ]] && t=$((t * 1000))
    else
        # датчик AMD показує одну мить і часто каже 100, коли карта майже спить: беремо середнє з кількох
        { read -r b < "$d/gpu_busy_percent"; } 2>/dev/null
        if [[ $b =~ ^[0-9]+$ ]]; then
            [ -n "${z:-}" ] || exec {z}<> <(:)
            samples=1; runs=9; delay=0.02
            [ "$quick" = 1 ] && { runs=2; delay=0.01; }
            for ((j = 0; j < runs; j++)); do
                read -rt "$delay" -u "$z"
                read -r x < "$d/gpu_busy_percent" && [[ $x =~ ^[0-9]+$ ]] && { b=$((b + x)); samples=$((samples + 1)); }
            done 2>/dev/null
            b=$((b / samples))
        fi
        for f in "$d"/hwmon/hwmon*/temp1_input; do { read -r t < "$f"; } 2>/dev/null; break; done
    fi
    [[ $t =~ ^[0-9]+$ ]] || t=0
    if [[ $b =~ ^[0-9]+$ ]]; then [ "$b" -gt "$g" ] && { g=$b; gt=$t; }; elif [ "$g" -lt 0 ] && [ "$gt" = 0 ]; then gt=$t; fi
done
echo "$g"
heat() { # перший датчик процесора, який знайдеться
    local h n v
    for h in /sys/class/hwmon/hwmon*; do
        { read -r n < "$h/name"; } 2>/dev/null
        [[ $n =~ ^(k10temp|coretemp|zenpower|cpu_thermal)$ ]] && { v=; { read -r v < "$h/temp1_input"; } 2>/dev/null; [ -n "$v" ] && { echo "$v"; return; }; }
    done
    for h in /sys/class/thermal/thermal_zone*; do
        { read -r n < "$h/type"; } 2>/dev/null
        [[ $n =~ ^(x86_pkg_temp|cpu.*|acpitz)$ ]] && { v=; { read -r v < "$h/temp"; } 2>/dev/null; [ -n "$v" ] && { echo "$v"; return; }; }
    done
    echo 0
}
heat
echo "$gt"
[ "$want_layout" = 1 ] && bash "$(dirname "$0")/ctl.sh" -j devices | python3 -c 'import json,sys; k=json.load(sys.stdin)["keyboards"]; print(next((x["active_keymap"] for x in k if x.get("main")), "?"))'
exit 0
