import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// VPN через NetworkManager: список, перемикач, додавання з файла
Scope {
    id: v
    property bool watch: false          // меню відкрите: стежимо
    property var list: []               // { id, name, kind, on }
    property var found: []              // файли .conf і .ovpn у Завантаженнях
    property string busy: ""            // uuid, з яким працюємо, або шлях файла
    property string error: ""
    property string last: ""            // яким користувались останнім
    readonly property var active: list.find(i => i.on) ?? null
    signal told(string text, bool on)

    function refresh() { ask.running = true }
    function look() { find.running = true }
    onWatchChanged: if (watch) refresh(); else error = ""
    Timer { interval: 4000; repeat: true; running: v.watch && v.busy === ""; onTriggered: v.refresh() }
    Component.onCompleted: refresh()
    Process {
        id: ask
        command: ["sh", "-c", "LC_ALL=C nmcli -t -f UUID,TYPE,ACTIVE,NAME connection show"]
        stdout: StdioCollector { onStreamFinished: {
            const l = []
            for (const s of text.split("\n")) {
                const p = s.split(":")
                if (p.length > 3 && (p[1] === "vpn" || p[1] === "wireguard")) l.push({ id: p[0], kind: p[1] === "vpn" ? "OpenVPN" : "WireGuard", on: p[2] === "yes", name: p.slice(3).join(":").replace(/\\(.)/g, "$1") })
            }
            l.sort((a, b) => a.name.localeCompare(b.name))
            if (JSON.stringify(l) !== JSON.stringify(v.list)) v.list = l
        } }
    }
    // лише справжні файли WireGuard та OpenVPN; вміст далі не йде
    Process {
        id: find
        command: ["sh", "-c", 'd=$(xdg-user-dir DOWNLOAD 2>/dev/null); find "${d:-$HOME/Downloads}" -maxdepth 2 -type f \\( -name "*.conf" -o -name "*.ovpn" \\) -size -200k 2>/dev/null | while IFS= read -r f; do grep -qE "^\\[Interface\\]|^(client|remote )" "$f" && printf "%s\\n" "$f"; done | head -n 6']
        stdout: StdioCollector { onStreamFinished: v.found = text.split("\n").filter(x => x) }
    }
    function toggle(i) {
        if (busy) return
        busy = i.id; error = ""; last = i.id
        act.off = i.on; act.name = i.name
        // WireGuard не питає сервер, тож другий тунель спершу знімаємо
        const other = !i.on && active ? active.id : ""
        act.command = ["sh", "-c", '[ -n "$3" ] && nmcli -w 10 connection down uuid "$3" >/dev/null 2>&1; LC_ALL=C nmcli -w 25 connection "$1" uuid "$2" 2>&1', "sh", i.on ? "down" : "up", i.id, other]
        act.running = true
    }
    // кнопка на головній: вмикає останній або єдиний; false: треба вибирати
    function flip() {
        const i = active ?? list.find(x => x.id === last) ?? (list.length === 1 ? list[0] : null)
        if (!i) return false
        toggle(i); return true
    }
    Process {
        id: act
        property bool off
        property string name
        property string out
        stdout: StdioCollector { onStreamFinished: act.out = text }
        onExited: code => { v.busy = ""; v.refresh(); if (code === 0) v.told(name, !off); else v.error = /secret|password/i.test(act.out) ? L.t("Потрібен пароль: збережи його в налаштуваннях мережі") : L.t("Не вдалося підключитись") }
    }
    function add(file) {
        if (busy) return
        busy = file; error = ""
        // сам не підключається: вмикає людина
        put.command = ["sh", "-c", `
            case $1 in *.ovpn) t=openvpn;; *) t=wireguard; grep -q "^\\[Interface\\]" "$1" || t=openvpn;; esac
            f=$1
            if [ $t = wireguard ]; then
                # назва файла стає назвою інтерфейсу: до 15 простих знаків
                n=$(basename "$1" .conf | tr -cd 'A-Za-z0-9_-' | cut -c1-15)
                d=$(mktemp -d "$XDG_RUNTIME_DIR/driftline-vpn.XXXXXX") || exit 1; trap 'rm -rf "$d"' EXIT
                f=$d/\${n:-vpn}.conf; cp "$1" "$f"
            fi
            o=$(LC_ALL=C nmcli connection import type $t file "$f" 2>&1) || { case $o in *plugin*|*"not installed"*) exit 3;; esac; exit 1; }
            u=$(printf %s "$o" | grep -oE '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}' | head -n1)
            [ -n "$u" ] && nmcli connection modify uuid "$u" connection.autoconnect no && nmcli connection down uuid "$u" >/dev/null 2>&1
            exit 0`, "sh", file]
        put.running = true
    }
    Process { id: put; onExited: code => { v.busy = ""; v.refresh(); v.error = code === 0 ? "" : code === 3 ? L.t("Для OpenVPN встанови пакет networkmanager-openvpn") : L.t("Файл не підійшов") } }
    function drop(i) { if (!busy) { busy = i.id; del.command = ["nmcli", "connection", "delete", "uuid", i.id]; del.running = true } }
    Process { id: del; onExited: { v.busy = ""; v.refresh() } }
}
