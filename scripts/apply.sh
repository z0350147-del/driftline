#!/usr/bin/env bash
# accent1 accent2 background text (hex without #)
d=$(dirname "$(dirname "$(realpath "$0")")")
echo "hl.config({ general = { col = { active_border = { colors = { \"rgba($1ee)\", \"rgba($2ee)\" }, angle = 45 } } } })" > "$d/colors.lua"
if [ "${DRIFT_WM:-Hyprland}" = Hyprland ]; then hyprctl eval "dofile('$d/colors.lua')"; else bash "$d/scripts/ctl.sh" paint; fi
mkdir -p ~/.config/kitty
printf 'background #%s\nforeground #%s\ncursor #%s\nselection_background #%s\nselection_foreground #%s\nurl_color #%s\n' "$3" "$4" "$1" "$1" "$3" "$2" > ~/.config/kitty/driftline.conf
grep -qs '^include driftline.conf' ~/.config/kitty/kitty.conf || printf '\ninclude driftline.conf\n' >> ~/.config/kitty/kitty.conf
pkill -USR1 -x kitty || true
