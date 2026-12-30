#!/usr/bin/env bash
# wall.sh [картинка | --random]  — без аргументу бере наступну з теки шпалер
d=$(dirname "$(dirname "$(realpath "$0")")")
get() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' "$d/settings.json" "$1"; }
f="$1"
if [ -z "$f" ] || [ "$f" = "--random" ]; then
  walls=$(get wallpaperDir); walls=${walls:-$HOME/Pictures/Wallpapers}
  mapfile -t all < <(find -L "$walls" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort)
  [ ${#all[@]} -eq 0 ] && { notify-send Driftline "Put a picture in $walls"; exit 1; }
  cur=$(get wallpaper); f="${all[0]}"
  for i in "${!all[@]}"; do [ "${all[$i]}" = "$cur" ] && f="${all[$(( (i+1) % ${#all[@]} ))]}"; done
  if [ "$1" = "--random" ]; then f=$(printf '%s\n' "${all[@]}" | grep -vxF -- "$cur" | shuf -n 1); f="${f:-$cur}"; fi
fi
python3 "$d/scripts/set.py" wallpaper "$(realpath -s "$f")"
if [ "$(get matugen)" = "True" ]; then bash "$d/scripts/matugen.sh"; fi
