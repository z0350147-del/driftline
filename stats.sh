head -n1 /proc/stat
awk '/^MemTotal/{t=$2}/^MemAvailable/{a=$2}END{print t, a}' /proc/meminfo
df -P / | awk 'NR==2{print $3, $2}'
i=$(ip route show default | awk '{print $5; exit}')
echo "$(cat /sys/class/net/$i/statistics/rx_bytes 2>/dev/null || echo 0) $(cat /sys/class/net/$i/statistics/tx_bytes 2>/dev/null || echo 0) ${i:-none}"
cat /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -n1 | grep . || echo 0
temp() { for h in /sys/class/hwmon/hwmon*; do if grep -qE "$1" $h/name; then cat $h/temp1_input; return; fi; done; echo 0; }
temp 'k10temp|coretemp|zenpower'
temp amdgpu
hyprctl -j devices | python -c 'import json,sys; k=json.load(sys.stdin)["keyboards"]; print(next((x["active_keymap"] for x in k if x.get("main")), "?"))'
