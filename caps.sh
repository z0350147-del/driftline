#!/usr/bin/env bash
# caps.sh: пише 1 або 0, коли Caps Lock змінився. Без дочірніх процесів; зникає разом із панеллю
shopt -s nullglob
exec {wait}<> <(:)
was=
while [ -d "/proc/$PPID" ]; do
    on=0
    for f in /sys/class/leds/*capslock/brightness; do { read -r v < "$f"; } 2>/dev/null && [ "$v" = 1 ] && on=1; done
    [ "$on" = "$was" ] || echo "$on" || exit
    was=$on
    read -rt 0.5 -u "$wait"
done
