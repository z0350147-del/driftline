#!/usr/bin/env bash
# term.sh on | off | status: вигляд термінала Driftline. Свої конфіги людини лишаються, наше лише підключається
d=$(dirname "$(dirname "$(realpath "$0")")"); c=${XDG_CONFIG_HOME:-$HOME/.config}; k=$c/kitty/kitty.conf; f=$c/fish/conf.d/driftline.fish; line="include $d/term/kitty.conf"
case "$1" in
    status) [ -L "$f" ] && grep -qsxF "$line" "$k" && echo on || echo off; exit ;;
    on)
        miss=; for x in kitty fish starship fastfetch; do command -v $x > /dev/null || miss+=" $x"; done
        fc-list | grep -q "JetBrainsMono Nerd Font" || miss+=" ttf-jetbrains-mono-nerd"
        [ -z "$miss" ] || { echo "missing:$miss"; exit 1; }
        [ -e "$f" ] && [ ! -L "$f" ] && { echo "exists: $f"; exit 1; }
        mkdir -p "$c/kitty" "$c/fish/conf.d"; ln -sfn "$d/term/driftline.fish" "$f"
        grep -qsxF "$line" "$k" && exit
        [ -s "$k" ] && [ ! -e "$k.before-driftline" ] && cp "$k" "$k.before-driftline"
        printf '\n%s\n' "$line" >> "$k" ;;
    off)
        [ -L "$f" ] && rm "$f"
        # пишемо в той самий файл, а не поруч: kitty.conf може бути посиланням у dotfiles
        [ -f "$k" ] && t=$(grep -vxF "$line" "$k") && printf '%s\n' "$t" > "$k" ;;
esac
pkill -USR1 -x kitty || true
