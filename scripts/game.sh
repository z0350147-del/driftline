#!/usr/bin/env bash
# game.sh [win] [spaces] [layers] [soft]: поки йде гра, Hyprland не анімує названого, а soft знімає розмиття з тінями.
# Без слів вертає все. Вертаємо лише те, що вимкнули самі: його записано в mark
[ "${DRIFT_WM:-Hyprland}" = Hyprland ] || exit 0
mark=${XDG_RUNTIME_DIR:-/tmp}/driftline-game
exec 9> "$mark.lock"; flock -w 5 9
was() { hyprctl getoption "$1" -j | grep -Eq '"(int|bool)": *(1|true)'; }
put() { case $1 in
    anim) hyprctl eval "hl.config({ animations = { enabled = $2 } })" ;;
    blur) hyprctl eval "hl.config({ decoration = { blur = { enabled = $2 } } })" ;;
    shadow) hyprctl eval "hl.config({ decoration = { shadow = { enabled = $2 } } })" ;;
esac; }
off() { was "$2" && echo "$1" >> "$mark" && put "$1" false; }
# окремі гілки анімацій: друкує пари «як вимкнути<TAB>як вернути».
# Гілка без своїх значень бере їх від батька, тож вертаємо саме їх. Саму fade не чіпаємо: від неї залежать і вікна, і меню
leaves() { hyprctl animations -j | python3 -I -c '
import json, sys
tree = {"win": "windows windowsIn windowsOut windowsMove border borderangle fadeIn fadeOut fadeSwitch fadeShadow fadeGlow fadeDim",
        "spaces": "workspaces workspacesIn workspacesOut specialWorkspace specialWorkspaceIn specialWorkspaceOut",
        "layers": "layers layersIn layersOut fadeLayers fadeLayersIn fadeLayersOut"}
all = {a["name"]: a for a in json.load(sys.stdin)[0]}
def above(n):
    if n == "specialWorkspace": return "workspaces"
    if n[-2:] == "In" or n[-3:] == "Out" or n == "windowsMove":
        p = n[:-4] if n == "windowsMove" else n[:-2] if n[-2:] == "In" else n[:-3]
        return p
    return "fade" if n.startswith("fade") and n != "fade" else "global"
def real(n):
    while not all[n]["overridden"] and n != "global": n = above(n)
    return all[n]
for part in sys.argv[1:]:
    for name in tree.get(part, "").split():
        if name not in all or not real(name)["enabled"]: continue
        v = real(name); speed = v["speed"]; curve = v["bezier"] or "default"
        kind, curve = ("spring", curve[7:]) if curve.startswith("spring:") else ("bezier", curve)
        style = ", style = \"" + v["style"] + "\"" if v["style"] else ""
        print(f"hl.animation({{ leaf = \"{name}\", enabled = false }})\thl.animation({{ leaf = \"{name}\", enabled = true, speed = {speed:g}, {kind} = \"{curve}\"{style} }})")
' "$@"; }
{
    if [ -e "$mark" ]; then
        had=$(cat "$mark"); rm -f "$mark"
        while IFS= read -r x; do
            case $x in hl.*) hyprctl eval "$x" ;; *) put "${x:-anim}" true ;; esac
        done <<< "$had"
    fi
    case " $* " in
        *win*spaces*layers*) off anim animations:enabled ;;   # усе разом: одним вимикачем
        *) leaves "$@" | while IFS=$'\t' read -r stop back; do echo "$back" >> "$mark"; hyprctl eval "$stop"; done ;;
    esac
    case " $* " in *" soft "*) off blur decoration:blur:enabled; off shadow decoration:shadow:enabled ;; esac
} > /dev/null 2>&1
exit 0
