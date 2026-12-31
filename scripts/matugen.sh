#!/usr/bin/env bash
# кольори зі шпалери: рахує palette.py, а тут лише розносимо їх по програмах
d=$(dirname "$(dirname "$(realpath "$0")")")
w=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("wallpaper", ""))' "$d/settings.json")
if [ ! -f "$w" ]; then python3 "$d/scripts/set.py" matugen true; exec bash "$d/scripts/wall.sh"; fi
read -r a b bg fg < <(python3 "$d/scripts/palette.py" set) && [ -n "$fg" ] || { notify-send Driftline "Matugen failed"; exit 1; }
bash "$d/scripts/apply.sh" "$a" "$b" "$bg" "$fg"
