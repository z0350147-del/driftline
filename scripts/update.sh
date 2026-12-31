#!/usr/bin/env bash
# update.sh mode <тека>    чи можна оновити: ok, dirty (є свої зміни), zip (скачано архівом); ні: own, foreign, nogit
# update.sh lack <тека>    яких програм бракує
# update.sh fill <тека> <файл>   поставити ці програми; пароль питає вікно панелі
# update.sh run <тека> <тег> <pid панелі> <файл> [auto]   оновити
# у файл пише fetch, pkgs, restart, done <тег> [kept] або fail <тег> <причина>
export GIT_TERMINAL_PROMPT=0
url=https://github.com/z0350147-del/driftline
repo='^(https://|git@|ssh://git@)github\.com[:/]z0350147-del/driftline(\.git)?/?$'
g() { git -C "$dir" -c user.name=driftline -c user.email=driftline@localhost "$@"; }

mode() {
    local top; [ -w "$dir" ] && command -v git > /dev/null || { echo nogit; return; }
    top=$(g rev-parse --show-toplevel 2>/dev/null)
    [ -n "$top" ] || { [ -f "$dir/shell.qml" ] && echo zip || echo nogit; return; }
    [ "$top" = "$dir" ] || { echo nogit; return; }
    local from; from=$(g config remote.origin.url) || { echo own; return; }
    [[ "$from" =~ $repo ]] || { echo foreign; return; }
    [ -z "$(g status --porcelain -uno)" ] || { echo dirty; return; }
    echo ok
}
tell() { printf '%s\n' "$*" > "$out.new" && mv "$out.new" "$out"; }
fail() { tell fail "$tag" "$1"; exit 1; }
start() { if [ -f "$dir/scripts/run.sh" ]; then setsid bash "$dir/scripts/run.sh" > /dev/null 2>&1 & else setsid qs -p "$dir" > /dev/null 2>&1 & fi; new=$!; }
ask() { timeout 3 qs ipc --pid "$1" call updates "$2" 2>/dev/null; }
here() { # номери панелей саме з цієї теки. Не за назвою процесу: після падіння вона інша, а driftline-slack починається так само
    qs list --all --json 2> /dev/null | python3 -c 'import json, os, sys
try: l = json.load(sys.stdin)
except ValueError: l = []
for i in l:
    if os.path.realpath(i["config_path"]) == os.path.realpath(sys.argv[1] + "/shell.qml"): print(i["pid"])' "$dir" 2> /dev/null
}
# зупинити зовсім: просто вбита панель може впасти на виході й піднятись знову
halt() { kill "$1" 2>/dev/null; for _ in {1..20}; do kill -0 "$1" 2>/dev/null || return; sleep 0.1; done; kill -KILL "$1" 2>/dev/null; }
# панель відповіла своєю версією: отже, завантажилась
alive() {
    local want; want=$(cat "$dir/VERSION")
    for _ in {1..50}; do
        [ "$(ask "$new" version)" = "$want" ] && return 0
        kill -0 "$new" 2>/dev/null || return 1
        sleep 0.5
    done
    return 1
}

# ── програми ──
lack() { bash "${1:-$dir/install.sh}" --missing 2>/dev/null; }
install() { # поки pacman працює, пишемо у файл, що ми живі
    local pid n=0 code
    case " $* " in
        *" bluez "*) pkexec sh -c 'pacman -S --needed --noconfirm "$@" || exit; systemctl enable --now bluetooth.service; exit 0' sh "$@" ;;
        *) pkexec pacman -S --needed --noconfirm "$@" ;;
    esac > "$out.log" 2>&1 < /dev/null 9>&- &
    pid=$!
    while kill -0 $pid 2>/dev/null; do tell pkgs "$tag" $((n++)); sleep 1; done
    wait $pid; code=$?
    # 126: людина закрила вікно пароля. Вдруге про ті самі програми під час оновлення не питаємо
    [ $code = 126 ] && echo "$*" > "$out.declined"
    return $code
}
fill() {
    local need; tag=-; exec 9> "$out.lock"; flock -n 9 || exit 0
    need=$(lack); [ -z "$need" ] && { tell filled; exit; }
    install $need; case $? in 0) rm -f "$out.declined"; tell filled ;; 126 | 127) tell idle ;; *) fail pkgs ;; esac
}

# ── свої зміни в коді: відкладаємо в латку, а після оновлення накладаємо знову ──
aside() {
    patch=$keep/$(date +%Y-%m-%d_%H-%M-%S).patch
    mkdir -p "$keep" && g diff --binary HEAD > "$patch" && [ -s "$patch" ] && g apply --check -R "$patch" 2>/dev/null
}
back() { g apply --3way "$patch" > /dev/null 2>&1 && g reset -q; }

run() {
    [[ "$tag" =~ ^v[0-9]+(\.[0-9]+){1,2}$ ]] || fail merge
    exec 9> "$out.lock"; flock -n 9 || exit 0
    local how old next need lua=0 patch= kept= tmp
    how=$(mode)
    if [ "$how" = zip ]; then
        # скачано архівом: робимо з теки звичайну копію тієї ж версії, особисті файли лишаються
        old=v$(cat "$dir/VERSION" 2>/dev/null); [[ "$old" =~ ^v[0-9]+(\.[0-9]+){1,2}$ ]] || fail merge
        g init -q -b main && g remote add origin "$url" &&
            timeout 180 git -C "$dir" fetch -q --no-tags origin "refs/tags/$old" 9>&- &&
            g reset -q FETCH_HEAD || { rm -rf "${dir:?}/.git"; fail offline; }
        how=$(mode)
    fi
    [ "$how" = ok ] || [ "$how" = dirty ] || fail "$how"
    timeout 180 git -C "$dir" fetch -q --no-tags origin "refs/tags/$tag" 9>&- || fail offline
    old=$(g rev-parse HEAD); next=$(g rev-parse 'FETCH_HEAD^{commit}') || fail merge
    g merge-base --is-ancestor "$old" "$next" || fail diverged
    g diff --quiet "$old" "$next" -- driftline.lua || lua=1

    # чого бракує новій версії, каже її ж установник. Без людини пароль не питаємо
    if [ "$auto" != auto ]; then
        tmp=$(mktemp); g show "$next:install.sh" > "$tmp"; need=$(lack "$tmp"); rm -f "$tmp"
        [ -z "$need" ] || [ "$need" = "$(cat "$out.declined" 2>/dev/null)" ] || install $need
    fi
    # поки качали, панель могла перезапуститись, а екран могли заблокувати
    kill -0 "$pid" 2>/dev/null || pid=$(here | head -1)
    [ "$(ask "$pid" calm)" = yes ] || fail busy
    [ "$(mode)" = ok ] || aside || fail dirty

    tell restart "$tag"
    qs kill --pid "$pid" > /dev/null 2>&1
    for _ in {1..40}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    kill -KILL "$pid" 2>/dev/null   # впала на виході й піднімає себе сама: див. run.sh
    [ -z "$patch" ] || g reset -q --hard
    if ! g merge -q --ff-only "$next" > /dev/null 2>&1; then
        [ -z "$patch" ] || back
        tell fail "$tag" merge; start 9>&-; exit 1
    fi
    [ -z "$patch" ] || back || { g reset -q --hard; kept=kept; }
    start 9>&-
    if ! alive && [ -n "$patch" ] && [ -z "$kept" ]; then
        # може, з новою версією не дружать саме ці зміни
        halt "$new"; g reset -q --hard; kept=kept; start 9>&-
    fi
    if alive; then
        [ $lua = 1 ] && hyprctl reload > /dev/null 2>&1
        tell done "$tag" $kept
    else
        # нова версія не завелась: вертаємо стару
        halt "$new"
        g reset -q --hard "$old"; [ -z "$patch" ] || back
        tell fail "$tag" broken; start 9>&-
    fi
}

dir=$(realpath "$2"); keep=${XDG_STATE_HOME:-$HOME/.local/state}/driftline/changes
case "$1" in
    mode) mode ;;
    lack) lack ;;
    fill) out=$3; fill ;;
    run) tag=${3:-}; pid=${4:-}; out=${5:-}; auto=${6:-}; run ;;
esac
exit
