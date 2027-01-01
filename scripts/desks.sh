#!/usr/bin/env bash
# desks.sh <тека оболонки>: чи відкривати стіл на тому моніторі, де людина зараз.
# Друкує «here», якщо так; «wheel», якщо колесо теж узяте зі зразка Hyprland. Вибір людини лежить у desks.lua
[ "${DRIFT_WM:-Hyprland}" = Hyprland ] || exit 0   # решта відкриває столи по-своєму
dir=$1; pick=$(grep -oE 'true|false' "$dir/desks.lua" 2>/dev/null | head -1)
[ "$pick" = false ] && exit
conf=$(find -L "${XDG_CONFIG_HOME:-$HOME/.config}/hypr" -maxdepth 3 -name '*.lua' ! -name driftline.lua -type f -size -200k -exec cat {} + 2>/dev/null | grep -vE '^[[:space:]]*--')
# чужі клавіші чіпаємо, лише коли це звичайні «SUPER + цифра» зі зразка
super() { grep -qE 'mainMod[[:space:]]*=[[:space:]]*"SUPER"' <<< "$conf" && mod='(mainMod|"SUPER)' || mod='"SUPER'; }
super
line() { grep -E "hl\.bind\([[:space:]]*$mod" <<< "$conf" | grep -vE 'SHIFT|ALT|CTRL' | grep -qE "$1"; }
if [ "$pick" = true ] || grep -q true "$dir/base.lua" 2>/dev/null || line 'dsp\.focus\(\{[[:space:]]*workspace[[:space:]]*=[[:space:]]*([A-Za-z_]+|"?[0-9]+"?)[[:space:]]*\}\)'; then echo here; fi
line 'mouse_down".*dsp\.focus\(\{[[:space:]]*workspace[[:space:]]*=[[:space:]]*"e[+-]1"' && echo wheel
exit 0
