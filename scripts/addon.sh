#!/usr/bin/env bash
# addon.sh walls <тека> : чи є там набір шпалер; walls-get <тека> <файл>: завантажити його
# addon.sh status | install <файл> | remove | open : файловий менеджер Slackwater поруч із Driftline
# status пише: on, here (стоїть у теці, але вимкнений), new (можна скачати), soon (ще не вийшов), offline, busy (тека зайнята чимось іншим)
export GIT_TERMINAL_PROMPT=0
shell=$(dirname "$(dirname "$(realpath "$0")")"); dir=$(dirname "$shell")/driftline-slack; bin=$HOME/.local/bin/driftline-slack
url=${DRIFTLINE_SLACK_REPO:-https://github.com/z0350147-del/driftline-slack}
out=$2
tell() { [ -z "$out" ] || { printf '%s\n' "$*" > "$out.new" && mv "$out.new" "$out"; }; }
fail() { tell fail "$1"; exit 1; }
here() { [ -f "$dir/install.sh" ] && [ -f "$dir/Pane.qml" ]; }
on() { here && [ "$(readlink -f "$bin" 2> /dev/null)" = "$(readlink -f "$dir")/bin/driftline-slack" ]; }
probe() { # сховище є, ще нема чи нема інтернету
    local said; said=$(timeout 15 git ls-remote "$url" HEAD 2>&1) && [ -n "$said" ] && { echo new; return; }
    case $said in *"not found"* | *"could not read Username"* | *"terminal prompts disabled"* | "") echo soon ;; *) echo offline ;; esac
}
lack() { bash "$shell/install.sh" --missing=slackwater 2> /dev/null; }

case "$1" in
    walls) compgen -G "$2/driftline-*.jpg" > /dev/null && echo on || echo new; exit ;;
    walls-get) out=$3; exec 9> "$out.lock"; flock -n 9 || exit 0; bash "$shell/install.sh" "--walls=$2" > "$out.log" 2>&1 9>&-; exit ;;
    status) if on; then echo on; elif here; then echo here; elif [ -n "$(ls -A "$dir" 2> /dev/null)" ]; then echo busy; else probe; fi ;;
    open) on && exec setsid "$bin" ;;
    remove) on || exit 0; bash "$dir/install.sh" remove > /dev/null 2>&1 || exit 1; bash "$(dirname "$(realpath "$0")")/ctl.sh" reload > /dev/null 2>&1 ;;
    install)
        exec 9> "$out.lock"; flock -n 9 || exit 0
        if ! here; then
            [ -z "$(ls -A "$dir" 2> /dev/null)" ] || fail busy
            tell fetch; part=$dir.part; rm -rf "$part"
            timeout 180 git clone -q --depth 1 "$url" "$part" 9>&- 2> /dev/null && [ -f "$part/Pane.qml" ] || { rm -rf "$part"; fail offline; }
            rmdir "$dir" 2> /dev/null; mv "$part" "$dir" || fail disk
        fi
        need=$(lack)
        if [ -n "$need" ]; then
            tell pkgs; bash "$shell/install.sh" --get $need > "$out.log" 2>&1 < /dev/null 9>&-
            case $? in 0) ;; 126 | 127) fail declined ;; *) fail pkgs ;; esac
        fi
        tell link; bash "$dir/install.sh" > "$out.log" 2>&1 9>&- || fail link
        bash "$(dirname "$(realpath "$0")")/ctl.sh" reload > /dev/null 2>&1; tell done ;;
esac
