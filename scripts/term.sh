#!/usr/bin/env bash
# term.sh on | off | status: вигляд термінала Driftline. Свої конфіги людини лишаються, наше лише підключається
d=$(dirname "$(dirname "$(realpath "$0")")"); c=${XDG_CONFIG_HOME:-$HOME/.config}; k=$c/kitty/kitty.conf; f=$c/fish/conf.d/driftline.fish; line="include $d/term/kitty.conf"
font() { # шрифт зі значками є пакетом не всюди: тоді беремо його там, де його роблять
    local to=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerd t; t=$(mktemp -d) || return
    curl -fsSL --retry 2 -m 300 https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$t" --wildcards 'JetBrainsMonoNerdFont-*' &&
        mkdir -p "$to" && mv "$t"/*.ttf "$to"/ && fc-cache "$to"
    rm -rf "$t"
}
case "$1" in
    status) [ -L "$f" ] && grep -qsxF "$line" "$k" && echo on || echo off; exit ;;
    on)
        miss=; for x in kitty fish starship fastfetch; do command -v $x > /dev/null || miss+=" $x"; done
        fc-list | grep "JetBrainsMono Nerd Font" > /dev/null || miss+=" ttf-jetbrains-mono-nerd"
        # чого в цій системі немає окремим пакетом, без того можна: fish сам перевіряє starship
        [ -z "$miss" ] || miss=$(bash "$d/install.sh" --hint $miss)
        [ -z "$miss" ] || { echo "missing:$miss"; exit 1; }
        fc-list | grep "JetBrainsMono Nerd Font" > /dev/null || font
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
