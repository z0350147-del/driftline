#!/usr/bin/env bash
# game.sh on | off: поки йде гра, Hyprland не анімує вікна. Вертаємо, лише якщо вимкнули самі
[ "${DRIFT_WM:-Hyprland}" = Hyprland ] || exit 0
mark=${XDG_RUNTIME_DIR:-/tmp}/driftline-game
if [ "$1" = on ]; then
    hyprctl getoption animations:enabled -j | grep -Eq '"(int|bool)": *(1|true)' && : > "$mark" && hyprctl eval "hl.config({ animations = { enabled = false } })"
else [ ! -e "$mark" ] || { rm -f "$mark"; hyprctl eval "hl.config({ animations = { enabled = true } })"; }; fi > /dev/null 2>&1
exit 0
