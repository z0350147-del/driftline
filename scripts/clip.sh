#!/usr/bin/env bash
# clip.sh: збирає історію буфера, поки жива панель. Якщо це вже робить чужий конфіг, чекає
while pgrep -u "$(id -u)" -f '^wl-paste .*cliphist' > /dev/null; do sleep 60; done
setpriv --pdeathsig TERM wl-paste --type image --watch cliphist store &
exec wl-paste --type text --watch cliphist store
