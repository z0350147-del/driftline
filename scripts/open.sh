#!/usr/bin/env bash
# open.sh terminal | browser | files [тека]: відкрити те, що справді стоїть на цьому комп'ютері
has() { command -v "$1" > /dev/null; }
at=${2:-}   # яку теку показати
first() { local c; for c in "$@"; do has "$c" && exec "$c" ${at:+"$at"}; done; }
app() { # запустити за назвою .desktop
    local g; [ -n "$1" ] || return
    for g in gtk-launch gtk4-launch; do has $g && $g "${1%.desktop}" ${at:+"$at"} > /dev/null 2>&1 && exit; done
}
how() { local h; h=$(bash "$(dirname "$(dirname "$(realpath "$0")")")/install.sh" --hint "$1" 2> /dev/null); echo "Install one: ${h:-$1}"; }
miss() { notify-send -a Driftline "$1" "$2"; exit 1; }
cd "$HOME" || exit
case $1 in
    terminal)
        [ -n "${TERMINAL:-}" ] && first "$TERMINAL"
        first kitty foot ghostty alacritty wezterm konsole ptyxis gnome-terminal xfce4-terminal xterm
        miss "No terminal found" "$(how kitty)" ;;
    browser)
        app "$(xdg-settings get default-web-browser 2> /dev/null)"
        first firefox zen-browser librewolf brave chromium google-chrome-stable vivaldi-stable
        miss "No browser found" "$(how firefox)" ;;
    files)
        [ -x "$HOME/.local/bin/driftline-slack" ] && exec "$HOME/.local/bin/driftline-slack" ${at:+"$at"}
        # kitty теж записана як програма для тек, і без вибраного менеджера система бере її
        want=$(xdg-mime query default inode/directory 2> /dev/null); [[ $want == kitty* ]] || app "$want"
        first dolphin nautilus thunar nemo pcmanfm-qt pcmanfm
        miss "No file manager found" "$(how thunar)" ;;
esac
