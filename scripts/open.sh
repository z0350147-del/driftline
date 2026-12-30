#!/usr/bin/env bash
# open.sh terminal | browser | files: відкрити те, що справді стоїть на цьому комп'ютері
has() { command -v "$1" > /dev/null; }
first() { local c; for c in "$@"; do has "$c" && exec "$c"; done; }
app() { # запустити за назвою .desktop
    local g; [ -n "$1" ] || return
    for g in gtk-launch gtk4-launch; do has $g && $g "${1%.desktop}" > /dev/null 2>&1 && exit; done
}
miss() { notify-send -a Driftline "$1" "$2"; exit 1; }
cd "$HOME" || exit
case $1 in
    terminal)
        [ -n "${TERMINAL:-}" ] && first "$TERMINAL"
        first kitty foot ghostty alacritty wezterm konsole ptyxis gnome-terminal xfce4-terminal xterm
        miss "No terminal found" "Install one: sudo pacman -S kitty" ;;
    browser)
        app "$(xdg-settings get default-web-browser 2> /dev/null)"
        first firefox zen-browser librewolf brave chromium google-chrome-stable vivaldi-stable
        miss "No browser found" "Install one: sudo pacman -S firefox" ;;
    files)
        [ -x "$HOME/.local/bin/driftline-slack" ] && exec "$HOME/.local/bin/driftline-slack"
        app "$(xdg-mime query default inode/directory 2> /dev/null)"
        first dolphin nautilus thunar nemo pcmanfm-qt pcmanfm
        miss "No file manager found" "Install one: sudo pacman -S thunar" ;;
esac
