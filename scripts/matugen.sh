#!/usr/bin/env bash
d=$(dirname "$(dirname "$(realpath "$0")")")
t=${XDG_CACHE_HOME:-$HOME/.cache}/driftline; mkdir -p "$t"
get() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' "$d/settings.json" "$1"; }
w=$(get wallpaper); m=$(get matugenMode); [ "$m" = light ] && card="#14000000" || { m=dark; card="#14ffffff"; }
if [ ! -f "$w" ]; then python3 "$d/scripts/set.py" matugen true; exec bash "$d/scripts/wall.sh"; fi
echo '{{colors.primary.default.hex_stripped}} {{colors.surface.default.hex_stripped}} {{colors.on_surface.default.hex_stripped}}' > "$t/matugen.in"
printf '[config]\n[templates.driftline]\ninput_path = "%s"\noutput_path = "%s"\n' "$t/matugen.in" "$t/matugen.out" > "$t/matugen.toml"
matugen image "$w" -m "$m" -c "$t/matugen.toml" --source-color-index 0 || matugen image "$w" -m "$m" -c "$t/matugen.toml" || { notify-send Driftline "Matugen failed"; exit 1; }
read -r a bg fg < "$t/matugen.out"
python3 "$d/scripts/set.py" matugen true color1 "#$a" color2 "#$a" background "#f2$bg" textColor "#$fg" cardColor "$card"
bash "$d/scripts/apply.sh" "$a" "$a" "$bg" "$fg"
