#!/usr/bin/env bash
# cursor.sh назва [розмір]: одягнути курсор; system: той, що був до Driftline
# cursor.sh hide секунди true|false: коли ховати (0: ніколи; друге: під час друку)
# Bibata не наша (автор ful1e5, GPL-3.0), тому один раз качається з його сторінки. Решта лежить у cursors/
d=$(dirname "$(dirname "$(realpath "$0")")"); data=${XDG_DATA_HOME:-$HOME/.local/share}/icons; old=${XDG_STATE_HOME:-$HOME/.local/state}/driftline-cursor.old
other() { [ "${DRIFT_WM:-Hyprland}" != Hyprland ]; }
key="org.gnome.desktop.interface"; sum=
if [ "$1" = hide ]; then
    [[ $2 =~ ^[0-9]+$ ]] || exit 1; [ "$3" = true ] && t=true || t=false
    # решта бере це з settings.json, а він пишеться за мить після вибору
    if other; then sleep 1; bash "$d/scripts/ctl.sh" paint; else hyprctl eval "hl.config({ cursor = { inactive_timeout = $2, hide_on_key_press = $t } })"; fi > /dev/null 2>&1; exit 0
fi
size=$2; [[ $size =~ ^[0-9]+$ ]] || size=24
case $1 in
    bibata) name=Bibata-Modern-Classic; sum=7d3495864e5bbef02f5e77de760b2905903b63c71495a78ef6306d19a3b556d8 ;;
    ice) name=Bibata-Modern-Ice; sum=a68cae60c4dc706350e194ebc91c5fe48bc7bc9d59e119555834a2a7ee5078ef ;;
    amber) name=Bibata-Modern-Amber; sum=58b7ac00ed3cb45acb6b917cb9807a553873f1cca5c91348c4abaebe638e5884 ;;
    sharp) name=Bibata-Original-Classic; sum=158b2e7e1b7f6d0eec1af80a93172960dd083b652fef7589575ee984673cc468 ;;
    system) name= ;;
    *) [[ $1 =~ ^[a-z]+$ ]] && [ -f "$d/assets/cursors/$1.tar.xz" ] || exit 1; name=Driftline-$1 ;;
esac
now=$(gsettings get $key cursor-theme 2> /dev/null | tr -d "'"); was=$(gsettings get $key cursor-size 2> /dev/null)
have() { [ -e "$data/$name/cursors/left_ptr" ] || [ -e "$HOME/.icons/$name/cursors/left_ptr" ] || [ -e "/usr/share/icons/$name/cursors/left_ptr" ] || [ -e "/run/current-system/sw/share/icons/$name/cursors/left_ptr" ]; }
if [ -n "$name" ]; then
    if ! have; then
        mkdir -p "$data" && tmp=$(mktemp -d "$data/.cursor.XXXXXX") || exit 1; trap 'rm -rf "$tmp"' EXIT; pack=$d/assets/cursors/$1.tar.xz
        if [ -n "$sum" ]; then
            pack=$tmp/b.tar.xz
            curl -fsSL -m 120 -o "$pack" "https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/$name.tar.xz" || exit 2
            echo "$sum  $pack" | sha256sum -c --quiet > /dev/null 2>&1 || exit 2
        fi
        tar xJf "$pack" -C "$tmp" && mv -T "$tmp/$name" "$data/$name" 2> /dev/null
        have || exit 1
    fi
    # запамʼятати, що було до нас
    mkdir -p "$(dirname "$old")"
    case $now in Driftline-* | "$name") ;; *) [ -e "$old" ] || printf '%s\n%s\n' "${now:-default}" "${was:-24}" > "$old" ;; esac
else
    [ -e "$old" ] || exit 0
    { read -r name; read -r size; } < "$old"; name=${name:-default}; size=${size:-24}
fi
other || hyprctl setcursor "$name" "$size" > /dev/null 2>&1
gsettings set $key cursor-theme "$name" 2> /dev/null; gsettings set $key cursor-size "$size" 2> /dev/null
[ "$1" = system ] && rm -f "$old"
other && { (sleep 1; bash "$d/scripts/ctl.sh" paint) > /dev/null 2>&1 & }
exit 0
