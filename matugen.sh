#!/usr/bin/env bash
d=$(dirname "$(realpath "$0")")
get() { python -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' "$d/settings.json" "$1"; }
w=$(get wallpaper); m=$(get matugenMode); [ "$m" = light ] && card="#14000000" || { m=dark; card="#14ffffff"; }
if [ ! -f "$w" ]; then python "$d/set.py" matugen true; exec bash "$d/wall.sh"; fi
echo '{{colors.primary.default.hex_stripped}} {{colors.surface.default.hex_stripped}} {{colors.on_surface.default.hex_stripped}}' > "$d/matugen.in"
printf '[config]\n[templates.driftline]\ninput_path = "%s"\noutput_path = "%s"\n' "$d/matugen.in" "$d/matugen.out" > "$d/matugen.toml"
matugen image "$w" -m "$m" -c "$d/matugen.toml" --source-color-index 0 || matugen image "$w" -m "$m" -c "$d/matugen.toml" || { notify-send Driftline "Matugen failed"; exit 1; }
read -r a bg fg < "$d/matugen.out"
python "$d/set.py" matugen true color1 "#$a" color2 "#$a" background "#f2$bg" textColor "#$fg" cardColor "$card"
bash "$d/apply.sh" "$a" "$a" "$bg" "$fg"
