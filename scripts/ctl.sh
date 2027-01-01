#!/usr/bin/env bash
# ctl.sh …: те саме, що hyprctl …, але в будь-якому менеджері вікон (див. wm.py)
[ "${DRIFT_WM:-${HYPRLAND_INSTANCE_SIGNATURE:+Hyprland}}" = Hyprland ] && exec hyprctl "$@"
exec python3 "$(dirname "$(realpath "$0")")/wm.py" "$@"
