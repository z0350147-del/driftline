#!/usr/bin/env bash
# run.sh                       запустити панель; розмір підбирається під кожен монітор
# run.sh restart <pid> [сторінка] [fresh]   замінити запущену панель собою, без заставки
# run.sh want <відсотки>       надрукувати потрібні розміри: «T1=0.7;T2=1»
d=$(dirname "$(dirname "$(realpath "$0")")")
set_=$d/settings.json; [ -f "$set_" ] || set_=$d/first.json   # найперший запуск: вибране в установнику
wm=$(python3 "$d/scripts/wm.py" name 2> /dev/null); export DRIFT_WM="${wm:-Hyprland}"
# змінна від минулого сеансу збила б з пантелику все, що питає Hyprland
[ "$DRIFT_WM" = Hyprland ] || unset HYPRLAND_INSTANCE_SIGNATURE
sizes() { # екран менший за 1920×1080: зменшуємо, щоб усе вміщалось. Більший не чіпаємо
    bash "$d/scripts/ctl.sh" -j monitors 2> /dev/null | python3 -c '
import json, sys
try: pct = float(sys.argv[1] or json.load(open(sys.argv[2])).get("uiScale", 100))
except Exception: pct = 100
out = []
for m in json.load(sys.stdin):
    a, b = sorted((m["width"] / m["scale"], m["height"] / m["scale"]))
    fit = max(0.7, min(1, round(min(b / 1920, a / 1080) * 20) / 20))
    out.append("%s=%g" % (m["name"], round(max(0.5, min(2, fit * pct / 100)), 3)))
print(";".join(out))' "$1" "$set_" 2> /dev/null
}
[ "$1" = want ] && { sizes "$2"; exit; }

# чужі значення запам'ятовуємо: програми з панелі мають отримати їх, а не наші
[ -n "${DRIFT_SCALE+x}" ] || export DRIFT_QT="${QT_SCALE_FACTOR:-}" DRIFT_QTS="${QT_SCREEN_SCALE_FACTORS:-}"
DRIFT_HOME=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("panelScreen", ""))' "$set_" 2> /dev/null); export DRIFT_HOME
unset DRIFT_QUIET DRIFT_PAGE DRIFT_FRESH
if [ "$1" = restart ]; then
    export DRIFT_QUIET=1 DRIFT_PAGE="${3:-}" DRIFT_FRESH="${4:-}"
    # чемно (qs kill) не можна: через помилку Qt Quickshell часто падає на виході, показує вікно «crashed» і піднімає себе вдруге
    if [[ $(cat "/proc/$2/comm" 2> /dev/null) =~ ^\.?(qs|quickshell)(-wra.*)?$ ]]; then
        kids=$(pgrep -P "$2"); kill -KILL "$2"
        [ -z "$kids" ] || kill $kids 2> /dev/null
        for _ in {1..40}; do kill -0 "$2" 2> /dev/null || break; sleep 0.05; done
    fi
fi
export DRIFT_SCALE; DRIFT_SCALE=$(sizes "")
# Qt не приймає для окремого екрана менше за 1: спільним стає найменший розмір, а решту доводимо до свого
read -r base each < <(python3 -c '
import sys
p = [x.rsplit("=", 1) for x in sys.argv[1].split(";") if x]; b = min([float(v) for _, v in p] or [1])
print("%g" % b, ";".join("%s=%.6g" % (n, float(v) / b) for n, v in p))' "$DRIFT_SCALE")
if [[ $DRIFT_SCALE =~ =(0|2|1\.) ]]; then export QT_SCALE_FACTOR=$base QT_SCREEN_SCALE_FACTORS=$each
else
    unset QT_SCALE_FACTOR QT_SCREEN_SCALE_FACTORS
    [ -z "$DRIFT_QT" ] || export QT_SCALE_FACTOR=$DRIFT_QT; [ -z "$DRIFT_QTS" ] || export QT_SCREEN_SCALE_FACTORS=$DRIFT_QTS
fi
# без теми значків Qt бачить лише hicolor, і частина програм лишається без значка
if [ -z "${QS_ICON_THEME:-}${QT_QPA_PLATFORMTHEME:-}" ]; then
    for i in "$(gsettings get org.gnome.desktop.interface icon-theme 2> /dev/null | tr -d "'")" Adwaita breeze; do
        [ -n "$i" ] && for p in "${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons" /usr/share/icons /run/current-system/sw/share/icons; do [ -f "$p/$i/index.theme" ] && { export QS_ICON_THEME=$i; break 2; }; done
    done
fi
# без systemd звук у сеансі ніхто не вмикає: піднімаємо самі, якщо його ще нема
if [ ! -d /run/systemd/system ] && command -v pipewire wireplumber pipewire-pulse > /dev/null && ! pgrep -xu "$(id -u)" pipewire > /dev/null; then
    (setsid pipewire & sleep 0.3; pgrep -xu "$(id -u)" wireplumber || setsid wireplumber & pgrep -xfu "$(id -u)" "(.*/)?pipewire-pulse" || setsid pipewire-pulse &) > /dev/null 2>&1
fi
# Firefox і програми на GTK питають файли в Slackwater, лише коли бачать це
[ ! -x "$HOME/.local/bin/driftline-slack" ] || export GTK_USE_PORTAL=1
# кнопка «Поставити собі» на сайті спільноти
bash "$d/scripts/link.sh" on > /dev/null 2>&1 &
# клавіші й кольори для менеджерів вікон, які не читають driftline.lua
[ "$DRIFT_WM" = Hyprland ] || python3 "$d/scripts/wmkeys.py" write "$DRIFT_WM" > /dev/null 2>&1
# памʼять: розподільник Quickshell (jemalloc) сам тримає про запас понад сотню мегабайтів. Просимо віддавати зайве системі
export MALLOC_CONF="${MALLOC_CONF:-thp:never,metadata_thp:disabled,narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:0}"
exec qs -p "$d"
