#!/usr/bin/env bash
# night.sh <температура>: нічне світло, поки працює. hyprsunset знає лише Hyprland, решта вміє спільний протокол
t=$1; [[ $t =~ ^[0-9]+$ ]] || exit 1
has() { command -v "$1" > /dev/null; }
[ "${DRIFT_WM:-Hyprland}" = Hyprland ] && has hyprsunset && exec hyprsunset -t "$t"
has gammastep && exec gammastep -m wayland -P -O "$t"
has wlsunset && exec wlsunset -t "$t" -T $((t + 1))
how=$(bash "$(dirname "$(dirname "$(realpath "$0")")")/install.sh" --hint gammastep 2> /dev/null)
notify-send -a Driftline "Night light needs gammastep" "Install it: ${how:-gammastep}"
exec sleep infinity
