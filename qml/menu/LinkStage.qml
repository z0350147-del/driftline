import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
import qs.qml.core

// меню Wi-Fi та Bluetooth у стилі музичного
Item {
    id: m
    property var cfg
    property var s
    property var h
    property string mode
    property var vpn
    property int start: -1      // з якої вкладки відкрити
    signal back()
    readonly property bool wifi: mode === "wifi"
    readonly property var bt: Bluetooth.defaultAdapter
    property bool late: false       // адаптер вставили вже після запуску панелі: Quickshell його не бачить, доки не запустити її наново
    property bool radio: false
    property bool managed: true     // NetworkManager запущений; без нього nmcli нічого не може
    property bool iwd: false        // мережею вже керує iwd: другого поруч не вмикаємо
    property var nets: []
    property string asking: ""
    property string status: ""
    // справжнє з’єднання: раз на секунду, поки меню відкрите
    property bool hasWifi: false
    property var net: ({ iface: "", ip: "", gw: "", link: "", dns: "", ping: "" })
    property real got: 0         // байтів з увімкнення комп’ютера
    property real gave: 0
    property real down: 0
    property real up: 0
    property var hist: new Array(60).fill(0)
    readonly property bool cable: wifi && !hasWifi
    function rate(b) { return b >= 1e6 ? (b / 1e6).toFixed(1) + L.t(" МБ/с") : Math.round(b / 1e3) + L.t(" КБ/с") }
    function size(b) { return b >= 1e9 ? (b / 1e9).toFixed(2) + L.t(" ГБ") : (b / 1e6).toFixed(1) + L.t(" МБ") }
    function syncRates() {
        if (!m.s || !m.h) return
        m.down = m.s.down * 1e6
        m.up = m.s.up * 1e6
        m.got = m.s.gotAll; m.gave = m.s.gaveAll
        m.hist = m.h.history("down").slice(-60).map(v => v * 1e6)
    }
    Connections {
        target: m.s
        ignoreUnknownSignals: true
        function onMeasured() { if (m.visible && m.wifi) m.syncRates() }
    }
    Process {
        id: probe
        command: ["sh", "-c", "export LC_ALL=C; r=$(ip route show default | head -n1); i=$(echo \"$r\" | awk '{print $5}'); g=$(echo \"$r\" | awk '{print $3}'); "
            + "if ls -d /sys/class/net/*/wireless >/dev/null 2>&1; then echo 1; else echo 0; fi; printf '%s\\n' \"$i\" \"$g\"; "
            + "[ -n \"$i\" ] || exit 0; "
            + "printf '%s\\n' \"$(ip -4 -o addr show dev $i | awk '{print $4; exit}')\" \"$(sed -n /^[1-9]/p /sys/class/net/$i/speed 2>/dev/null)\" \"$(awk '/^nameserver/{print $2; exit}' /etc/resolv.conf)\" \"$(ping -c1 -W1 $g | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p')\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                m.hasWifi = l[0] === "1"
                m.net = { iface: l[1] || "", gw: l[2] || "", ip: l[3] || "", link: l[4] || "", dns: l[5] || "", ping: l[6] || "" }
            }
        }
    }
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: m.visible && m.wifi; onTriggered: { m.syncRates(); probe.running = true } }
    readonly property bool powered: wifi ? radio : !!bt?.enabled
    readonly property var items: wifi ? nets : Bluetooth.devices.values.slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
    readonly property var active: items.find(i => i.connected) ?? null
    width: 880; height: 440

    onVisibleChanged: {
        if (visible) { intro.restart(); status = ""; asking = ""; if (wifi) scan.running = true }
        else if (!wifi && bt && bt.discovering) bt.discovering = false
    }
    ParallelAnimation {
        id: intro
        NumberAnimation { target: left; property: "x"; from: -50; to: 0; duration: m.cfg.animationMs * Load.k; easing.type: Load.back }
        NumberAnimation { target: right; property: "x"; from: 372; to: 322; duration: m.cfg.animationMs * Load.k; easing.type: Load.back }
        NumberAnimation { target: m; property: "opacity"; from: 0; to: 1; duration: 300 }
    }

    Process {
        id: scan
        command: ["sh", "-c", "export LC_ALL=C; for s in NetworkManager iwd; do bash \"$0\" on $s && echo active || echo no; done; nmcli radio wifi; nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list", Quickshell.shellPath("scripts/sys.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                m.managed = lines.shift() === "active"; m.iwd = lines.shift() === "active"
                m.radio = lines[0] === "enabled"; if (lines[0] === "enabled" || lines[0] === "disabled") lines.shift()
                const seen = {}
                for (const l of lines) {
                    const p = l.split(":")
                    if (p.length < 4) continue
                    const name = p.slice(3).join(":").replace(/\\(.)/g, "$1")
                    if (!name || (seen[name] && p[0] !== "*")) continue
                    seen[name] = { name: name, signal: Number(p[1]), secure: p[2] !== "", connected: p[0] === "*" }
                }
                m.nets = Object.values(seen).sort((a, b) => (b.connected - a.connected) || (b.signal - a.signal))
            }
        }
    }
    Timer { interval: 8000; repeat: true; running: m.visible && m.wifi && m.asking === ""; onTriggered: scan.running = true }
    Process {
        id: nm
        property string ssid
        property bool secure
        onExited: code => {
            const ask = code !== 0 && secure
            m.status = code === 0 || (ask && !command.includes("password")) ? "" : L.t("Не вдалося")   // пароля ще не питали: це не помилка
            if (ask) m.asking = ssid
            scan.running = true
        }
    }
    function run(args, ssid, secure) {
        if (nm.running) return
        nm.ssid = ssid; nm.secure = secure; nm.command = args[0] === "pkexec" ? args : ["nmcli"].concat(args)
        status = L.t("Зачекай…"); nm.running = true
    }
    Process {
        id: plug
        command: ["sh", "-c", "ls /sys/class/bluetooth 2>/dev/null | grep -q hci && bash \"$0\" on bluetooth", Quickshell.shellPath("scripts/sys.sh")]
        onExited: code => m.late = code === 0 && !m.bt
    }
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: m.visible && !m.wifi && !m.bt; onTriggered: plug.running = true }
    function rescan() { scan.running = true }
    function power() {
        if (wifi && !managed) { if (!iwd) run(["pkexec", "bash", Quickshell.shellPath("scripts/sys.sh"), "enable", "NetworkManager"], "", false) }
        else if (wifi) run(["radio", "wifi", radio ? "off" : "on"], "", false)
        else if (bt) bt.enabled = !bt.enabled
        else if (late) Screens.lost = true      // запустить наново, щойно можна: не під час запису й не на блокуванні
    }
    function pick(i) {
        if (wifi) {
            if (i.connected) run(["connection", "down", "id", i.name], i.name, false)
            else run(["device", "wifi", "connect", i.name], i.name, i.secure)
        } else if (i.connected) i.disconnect()
        else if (i.paired) i.connect()
        else i.pair()
    }

    WifiStage { stage: m; visible: m.wifi; anchors.fill: parent }
    BtStage { stage: m; visible: !m.wifi; anchors.fill: parent }

    Card {
        id: left
        cfg: m.cfg; width: 310; height: 440; visible: false
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: 40; width: 220; height: 220
            radius: m.powered ? 110 : 40
            color: m.powered ? m.cfg.color1 : Theme.fade(0.08)
            Behavior on radius { NumberAnimation { duration: 450 * Load.k; easing.type: Load.back } }
            Behavior on color { ColorAnimation { duration: 300 * Load.k } }
            Icon { anchors.centerIn: parent; width: 96; height: 96; name: m.wifi ? "net" : "bt"; tint: m.powered ? Theme.bg : Theme.text }
            MouseArea { anchors.fill: parent; onClicked: { Sfx.pick(); m.power() } }
        }
        T { y: 290; x: 20; width: 270; horizontalAlignment: Text.AlignHCenter; text: m.active ? m.active.name : m.wifi ? "Wi-Fi" : "Bluetooth"; font { pixelSize: 20; bold: true } }
        T { y: 322; x: 20; width: 270; horizontalAlignment: Text.AlignHCenter; opacity: 0.6; text: m.status || (!m.powered ? L.t("Вимкнено") : m.active ? L.t("Підключено") : L.t("Не підключено")) }
        T { y: 404; x: 20; width: 270; horizontalAlignment: Text.AlignHCenter; opacity: 0.45; font.pixelSize: 11; text: L.t("Клік по колу вмикає та вимикає") }
    }

    Item {
        id: right
        visible: false
        x: 322; width: 558; height: 440
        Rectangle {
            width: 40; height: 40; radius: 20; color: Theme.fade(bm.containsMouse ? 0.18 : 0.08)
            Icon { anchors.centerIn: parent; name: "arrow"; rotation: 180 }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); m.back() } }
        }
        T { x: 54; y: 9; text: m.wifi ? L.t("Мережі") : L.t("Пристрої"); font { pixelSize: 16; bold: true } }
        Rectangle {
            anchors.right: parent.right; width: 110; height: 40; radius: 20
            color: !m.wifi && m.bt?.discovering ? m.cfg.color1 : Theme.fade(sm.containsMouse ? 0.18 : 0.08)
            T { anchors.centerIn: parent; text: !m.wifi && m.bt?.discovering ? L.t("Шукаю…") : L.t("Пошук"); color: !m.wifi && m.bt?.discovering ? Theme.bg : Theme.text }
            MouseArea {
                id: sm; anchors.fill: parent; hoverEnabled: true
                onClicked: if (m.wifi) scan.running = true; else if (m.bt) m.bt.discovering = !m.bt.discovering
            }
        }
        ListView {
            y: 52; width: parent.width; height: parent.height - y - (m.asking ? 52 : 0)
            clip: true; spacing: 7; boundsBehavior: Flickable.StopAtBounds
            model: m.powered ? m.items : []
            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool on: modelData.connected
                width: ListView.view.width; height: 48; radius: on ? 15 : 24
                color: on ? m.cfg.color1 : Theme.fade(rm.containsMouse ? 0.14 : 0.06)
                Behavior on radius { NumberAnimation { duration: 250 * Load.k } }
                Behavior on color { ColorAnimation { duration: 200 * Load.k } }
                T { x: 18; width: parent.width - 180; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; color: row.on ? Theme.bg : Theme.text }
                T {
                    anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
                    color: row.on ? Theme.bg : Theme.text; opacity: 0.7
                    text: m.wifi ? (row.modelData.secure ? L.t("пароль · ") : "") + row.modelData.signal + "%"
                        : row.on ? (row.modelData.batteryAvailable ? Math.round(row.modelData.battery * 100) + "%" : L.t("Відключити"))
                        : row.modelData.paired ? L.t("Підключити") : L.t("Спарити")
                }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); m.pick(row.modelData) } }
            }
        }
        Rectangle {
            visible: m.asking !== ""
            y: parent.height - height; width: parent.width; height: 44; radius: 22; color: Theme.fade(0.08)
            T { x: 18; anchors.verticalCenter: parent.verticalCenter; visible: !pw.text; opacity: 0.5; text: L.t("Пароль для ") + m.asking + L.t(", потім Enter") }
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: pw
                anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
                verticalAlignment: TextInput.AlignVCenter; clip: true; echoMode: TextInput.Password; color: Theme.text; font.pixelSize: 14
                onVisibleChanged: { text = ""; if (visible) forceActiveFocus(); else m.forceActiveFocus() }
                onAccepted: { const s = m.asking; m.asking = ""; m.run(["device", "wifi", "connect", s, "password", text], s, true) }
            }
        }
    }
}
