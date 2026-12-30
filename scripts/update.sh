#!/usr/bin/env bash
# update.sh mode <тека>                          чи можна оновити: ok, nogit, foreign, dirty
# update.sh run <тека> <тег> <pid панелі> <файл>  оновити; у файл пише fetch, restart, done або fail <тег> <причина>
export GIT_TERMINAL_PROMPT=0
repo='^(https://|git@|ssh://git@)github\.com[:/]z0350147-del/driftline(\.git)?/?$'

mode() {
    [ "$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" = "$dir" ] || { echo nogit; return; }
    [[ "$(git -C "$dir" config remote.origin.url)" =~ $repo ]] || { echo foreign; return; }
    [ -z "$(git -C "$dir" status --porcelain -uno)" ] || { echo dirty; return; }
    echo ok
}
tell() { printf '%s\n' "$*" > "$out.new" && mv "$out.new" "$out"; }
fail() { tell fail "$tag" "$1"; exit 1; }
start() { if [ -f "$dir/scripts/run.sh" ]; then setsid bash "$dir/scripts/run.sh" > /dev/null 2>&1 & else setsid qs -p "$dir" > /dev/null 2>&1 & fi; new=$!; }
ask() { timeout 3 qs ipc --pid "$1" call updates "$2" 2>/dev/null; }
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

run() {
    [[ "$tag" =~ ^v[0-9]+(\.[0-9]+){1,2}$ ]] || fail merge
    exec 9> "$out.lock"; flock -n 9 || exit 0
    [ "$(mode)" = ok ] || fail dirty
    timeout 180 git -C "$dir" fetch -q --no-tags origin "refs/tags/$tag" 9>&- || fail offline
    local old next lua=0
    old=$(git -C "$dir" rev-parse HEAD); next=$(git -C "$dir" rev-parse 'FETCH_HEAD^{commit}') || fail merge
    git -C "$dir" merge-base --is-ancestor "$old" "$next" || fail diverged
    git -C "$dir" diff --quiet "$old" "$next" -- driftline.lua || lua=1
    # поки качали, екран могли заблокувати
    [ "$(ask "$pid" calm)" = yes ] || fail busy

    tell restart "$tag"
    qs kill --pid "$pid" > /dev/null 2>&1
    for _ in {1..40}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    if ! git -C "$dir" merge -q --ff-only "$next" > /dev/null 2>&1; then
        tell fail "$tag" merge; start 9>&-; exit 1
    fi
    start 9>&-
    if alive; then
        [ $lua = 1 ] && hyprctl reload > /dev/null 2>&1
        tell done "$tag"
    else
        # нова версія не завелась: вертаємо стару
        kill "$new" 2>/dev/null; sleep 1
        git -C "$dir" reset -q --keep "$old"
        tell fail "$tag" broken; start 9>&-
    fi
}

dir=$(realpath "$2"); tag=${3:-}; pid=${4:-}; out=${5:-}
case "$1" in
    mode) mode ;;
    run) run ;;
esac
exit
