#!/usr/bin/env bash
# link.sh on: посилання driftline:// із сайту відкриває ця панель; off: прибрати. link.sh driftline://look/<номер>: показати вигляд
d=$(dirname "$(dirname "$(realpath "$0")")"); app=${XDG_DATA_HOME:-$HOME/.local/share}/applications/driftline-link.desktop
case "$1" in
    on)
        want=$(printf '[Desktop Entry]\nType=Application\nName=Driftline\nExec="%s/scripts/link.sh" %%u\nNoDisplay=true\nTerminal=false\nMimeType=x-scheme-handler/driftline;' "$d")
        [ "$(cat "$app" 2> /dev/null)" = "$want" ] && exit 0
        mkdir -p "${app%/*}" && printf '%s\n' "$want" > "$app" || exit 0
        command -v update-desktop-database > /dev/null && update-desktop-database "${app%/*}" 2> /dev/null
        command -v xdg-mime > /dev/null && xdg-mime default driftline-link.desktop x-scheme-handler/driftline 2> /dev/null; exit 0 ;;
    off) rm -f "$app" ;;
    *) [[ $1 =~ ^driftline://look/([a-z][a-z0-9-]{2,40}|[1-9][0-9]{0,8})/?$ ]] && exec qs -p "$d" ipc call looks get "${BASH_REMATCH[1]}" ;;
esac
