import Quickshell.Io
import QtQuick

// Wi-Fi: круг із хвилями в центрі, живі нитки тягнуться до мереж
Item {
    id: w
    property var stage
    readonly property var cfg: stage.cfg
    property real t: 0
    property int page: 0
    property string pending: ""
    readonly property var all: stage.powered ? stage.items : []
    readonly property int pages: Math.max(1, Math.ceil(all.length / 6))
    property var order: []
    onAllChanged: {
        const names = all.map(n => n.name)
        order = order.filter(n => names.indexOf(n) >= 0).concat(names.filter(n => order.indexOf(n) < 0))
    }
    readonly property var shown: order.map(n => all.find(x => x.name === n)).filter(x => !!x).slice((page % pages) * 6, (page % pages) * 6 + 6)
    readonly property var live: stage.powered ? stage.active : null
    readonly property real sweep: (t * 0.9) % (2 * Math.PI)

    // IP, MAC і швидкість підключеної мережі
    property var info: ["", "", ""]
    onLiveChanged: if (live && !stage.demo) details.running = true
    Process {
        id: details
        command: ["sh", "-c", "export LC_ALL=C; d=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2==\"wifi\"{print $1;exit}'); echo \"$(ip -4 -o addr show \"$d\" | awk '{print $4; exit}')\"; cat /sys/class/net/$d/address; nmcli -t -f IN-USE,RATE device wifi list | grep '^\\*' | cut -d: -f2"]
        stdout: StdioCollector { onStreamFinished: w.info = text.split("\n") }
    }

    Timer { interval: 33; repeat: true; running: w.visible; onTriggered: { w.t += 0.033; threads.requestPaint(); water.requestPaint() } }
    Timer { id: calm; interval: 1600; onTriggered: if (w.stage.status === "Зачекай…") restart(); else w.pending = "" }

    Canvas {
        id: threads
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.lineCap = "round"
            // орбіти з крапок
            c.fillStyle = w.cfg.color1
            for (const r of [[170, 112], [260, 165]])
                for (let j = 0; j < 90; j++) {
                    const q = j / 90 * 2 * Math.PI + w.t * (r[0] > 200 ? -0.04 : 0.06)
                    c.globalAlpha = j % 9 ? 0.16 : 0.6
                    c.beginPath(); c.arc(440 + Math.cos(q) * r[0], 220 + Math.sin(q) * r[1], j % 9 ? 1 : 2.2, 0, 2 * Math.PI); c.fill()
                }
            // радар: промінь підсвічує мережі, повз які проходить
            if (w.stage.powered)
                for (let j = 0; j < 14; j++) {
                    c.globalAlpha = 0.07 * (1 - j / 14)
                    c.beginPath(); c.moveTo(440, 220)
                    c.arc(440, 220, 205, w.sweep - (j + 1) * 0.06, w.sweep - j * 0.06); c.fill()
                }
            for (let i = 0; i < slots.count; i++) {
                const n = slots.itemAt(i)
                if (!n || n.k < 0.02) continue
                const ex = i % 2 ? n.x : n.x + n.width, ey = n.y + n.height / 2
                const a = Math.atan2(ey - 220, ex - 440)
                const sx = 440 + Math.cos(a) * 92, sy = 220 + Math.sin(a) * 92
                const dx = ex - sx, dy = ey - sy, len = Math.max(1, Math.hypot(dx, dy))
                const at = (u, off) => {
                    const o = (Math.sin(u * 7 - w.t * 2.5 + i) * 7 + off) * Math.sin(Math.PI * u)
                    return [sx + dx * u - dy / len * o, sy + dy * u + dx / len * o]
                }
                const strand = (to, width, alpha, color, twist) => {
                    if (to <= 0) return
                    c.globalAlpha = alpha; c.lineWidth = width; c.strokeStyle = color
                    c.beginPath()
                    for (let j = 0; j <= 40; j++) {
                        const u = j / 40 * to, q = at(u, twist === undefined ? 0 : Math.sin(u * 26 - w.t * 5 + twist) * 5)
                        if (j) c.lineTo(q[0], q[1]); else c.moveTo(q[0], q[1])
                    }
                    c.stroke()
                }
                strand(n.k, 1.2, 0.28, w.cfg.color1)
                const g = n.cord * n.k
                if (g < 0.01) continue
                strand(g, 12, 0.18, w.cfg.color1)
                strand(g, 2.8, 1, w.cfg.color1, 0)
                strand(g, 2.8, 0.9, w.cfg.color2, Math.PI)
                // паростки вздовж шнура
                c.fillStyle = w.cfg.color2
                for (let j = 1; j < 9; j++) {
                    const u = j / 9, age = Math.max(0, Math.min(1, (g - u) * 7))
                    if (!age) continue
                    const side = j % 2 ? 1 : -1, root = at(u, 0), leaf = at(u + 0.025, side * 17 * age)
                    c.globalAlpha = 0.8; c.lineWidth = 1.4; c.strokeStyle = w.cfg.color2
                    c.beginPath(); c.moveTo(root[0], root[1]); c.quadraticCurveTo(at(u, side * 12 * age)[0], at(u, side * 12 * age)[1], leaf[0], leaf[1]); c.stroke()
                    c.beginPath(); c.arc(leaf[0], leaf[1], 3 * age, 0, 2 * Math.PI); c.fill()
                }
                c.fillStyle = "#ffffff"
                if (g < 0.98) {
                    // іскри на кінчику, поки росте
                    const tip = at(g, 0)
                    for (let j = 0; j < 9; j++) {
                        const q = j * 0.7 + w.t * 11, r = 5 + (w.t * 40 + j * 7) % 16
                        c.globalAlpha = 1 - r / 22
                        c.beginPath(); c.arc(tip[0] + Math.cos(q) * r, tip[1] + Math.sin(q) * r, 2, 0, 2 * Math.PI); c.fill()
                    }
                    c.globalAlpha = 1; c.beginPath(); c.arc(tip[0], tip[1], 5, 0, 2 * Math.PI); c.fill()
                } else
                    for (let j = 0; j < 8; j++) {
                        const q = at(((w.t * 0.6 - j * 0.018) % 1 + 1) % 1, 0)
                        c.globalAlpha = 1 - j / 8
                        c.beginPath(); c.arc(q[0], q[1], 4 - j * 0.35, 0, 2 * Math.PI); c.fill()
                    }
            }
        }
    }

    // круг із водою
    Rectangle {
        id: hub
        property real held: 0
        NumberAnimation { id: fill; target: hub; property: "held"; to: 1; duration: 1300; onFinished: { hub.held = 0; if (w.live) { w.pending = ""; w.stage.pick(w.live) } } }
        NumberAnimation { id: drain; target: hub; property: "held"; to: 0; duration: 350; easing.type: Easing.OutCubic }
        x: 350; y: 130; width: 180; height: 180; radius: 90; color: Theme.fade(0.07)
        Rectangle { anchors.centerIn: parent; z: -1; width: 180 + 44 * hub.held + (w.live ? 14 + 6 * Math.sin(w.t * 3) : 0); height: width; radius: width / 2; color: Qt.alpha(w.cfg.color1, 0.18 + 0.2 * hub.held) }
        scale: hm.pressed ? 0.92 : hm.containsMouse ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Canvas {
            id: water
            anchors.fill: parent
            property real level: w.stage.powered ? 0.62 : 0.04
            Behavior on level { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }
            onPaint: {
                const c = getContext("2d")
                c.reset()
                c.beginPath(); c.arc(90, 90, 90, 0, 2 * Math.PI); c.clip()
                const top = height * (1 - level)
                const layer = (shift, alpha, color) => {
                    c.globalAlpha = alpha; c.fillStyle = color
                    c.beginPath(); c.moveTo(0, height)
                    for (let px = 0; px <= width + 4; px += 4)
                        c.lineTo(px, top + Math.sin(px / 26 + w.t * 3 + shift) * 8)
                    c.lineTo(width, height); c.fill()
                }
                layer(2.2, 0.45, w.cfg.color2)
                layer(0, 0.9, w.cfg.color1)
                if (hub.held > 0) {
                    c.globalAlpha = 0.95; c.fillStyle = "#101014"; c.beginPath(); c.moveTo(0, height)
                    for (let px = 0; px <= width + 4; px += 4)
                        c.lineTo(px, height * (1 - hub.held) + Math.sin(px / 20 - w.t * 6) * 6 * (1 - hub.held))
                    c.lineTo(width, height); c.fill()
                }
            }
        }
        T { anchors.centerIn: parent; anchors.verticalCenterOffset: -12; text: "Wi-Fi"; font { pixelSize: 30; bold: true } style: Text.Outline; styleColor: "#80000000" }
        Smooth {
            x: 14; y: 110; width: 152; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; style: Text.Outline; styleColor: "#80000000"
            value: hub.held > 0 ? "Утримання…" : w.stage.status || (!w.stage.powered ? "Вимкнено" : w.live ? w.live.name : "Не підключено")
        }
        MouseArea {
            id: hm; anchors.fill: parent; hoverEnabled: true
            onPressed: if (w.live) { drain.stop(); fill.restart() }
            onReleased: if (hub.held > 0) { fill.stop(); drain.restart() }
            onCanceled: { fill.stop(); drain.restart() }
            onClicked: if (!w.live && hub.held === 0) w.stage.power()
        }
    }
    Repeater {
        model: [["IP", 440, 52], ["MAC", 340, 340], ["Швидкість", 540, 340]]
        Rectangle {
            id: chip
            required property var modelData
            required property int index
            property real k: w.live && w.visible && w.stage.asking === "" ? 1 : 0
            Behavior on k { SequentialAnimation {
                PauseAnimation { duration: w.live ? 700 + chip.index * 140 : 0 }
                NumberAnimation { duration: 500; easing.type: Easing.OutBack }
            } }
            x: 440 + (modelData[1] - 440) * k - width / 2
            y: 200 + (modelData[2] - 200) * k + Math.sin(w.t * 2 + index * 2) * 3
            width: 180; height: 42; radius: 14; color: "#1c1c1e"; opacity: Math.min(1, k); visible: k > 0.01; scale: 0.6 + 0.4 * k
            T { x: 14; y: 5; text: chip.modelData[0]; font.pixelSize: 10; opacity: 0.55 }
            Smooth { x: 14; y: 20; width: 152; font { pixelSize: 12; bold: true } value: w.stage.demo ? ["192.168.0.42", "a4:5e:60:12:9b:0f", "433 Мбіт/с"][chip.index] : w.info[chip.index] || "…" }
        }
    }

    Repeater {
        id: slots
        model: 6
        Rectangle {
            id: node
            required property int index
            readonly property var net: w.shown[index] ?? null
            property var last: null
            onNetChanged: if (net) last = net
            Component.onCompleted: if (net) last = net
            readonly property bool on: !!net?.connected
            readonly property bool busy: !!net && w.pending === net.name
            property real k: net && w.visible ? 1 : 0
            Behavior on k { SequentialAnimation {
                PauseAnimation { duration: node.net ? node.index * 70 : 0 }
                NumberAnimation { duration: 520; easing.type: Easing.OutCubic }
            } }
            property real cord: w.visible && on ? 1 : w.visible && busy ? 0.85 : 0
            Behavior on cord { NumberAnimation { duration: node.on ? 1500 : node.busy ? 3000 : 500; easing.type: Easing.InOutCubic } }
            readonly property real lit: {
                const a = Math.atan2(96 + Math.floor(index / 2) * 100 + 28 - 220, index % 2 ? 200 : -200)
                const gap = ((w.sweep - a) % (2 * Math.PI) + 2 * Math.PI) % (2 * Math.PI)
                return Math.max(0, 1 - gap / 1.4)
            }
            border { width: 1.5; color: Qt.alpha(w.cfg.color1, w.stage.powered ? lit : 0) }
            width: 210; height: 56; radius: on ? 18 : 28
            x: 335 + ((index % 2 ? 640 : 30) - 335) * k
            y: 192 + (96 + Math.floor(index / 2) * 100 - 192) * k
            opacity: k; visible: k > 0.01
            scale: nm.pressed ? 0.93 : nm.containsMouse ? 1.06 : 1
            color: on ? w.cfg.color1 : nm.containsMouse ? "#3a3a3c" : "#1c1c1e"
            Behavior on color { ColorAnimation { duration: 250 } }
            Behavior on radius { NumberAnimation { duration: 300 } }
            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
            Smooth { x: 18; y: 9; width: 174; value: node.last?.name ?? ""; color: node.on ? Theme.bg : Theme.text; font { pixelSize: 14; bold: true } }
            Smooth {
                x: 18; y: 31; width: 174; font.pixelSize: 11; dim: 0.7; color: node.on ? Theme.bg : Theme.text
                value: !node.last ? "" : (node.on ? "Утримуй круг · " : node.last.secure ? "Пароль · " : "Відкрита · ") + node.last.signal + "%"
            }
            MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; onClicked: if (node.net && !node.on) { w.pending = node.net.name; calm.restart(); w.stage.pick(node.net) } }
        }
    }

    Rectangle {
        x: parent.width - width - 4; y: parent.height - height - 4; width: 48; height: 48; radius: 24
        color: w.stage.powered ? w.cfg.color1 : Theme.fade(pm.containsMouse ? 0.18 : 0.08)
        scale: pm.pressed ? 0.86 : pm.containsMouse ? 1.08 : 1
        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        Icon { anchors.centerIn: parent; name: "power"; tint: w.stage.powered ? Theme.bg : Theme.text }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: w.stage.power() }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool on: false
        signal clicked()
        width: 90; height: 40; radius: 20
        color: on ? w.cfg.color1 : Theme.fade(pa.containsMouse ? 0.18 : 0.08)
        Behavior on color { ColorAnimation { duration: 180 } }
        T { anchors.centerIn: parent; text: pill.label; color: pill.on ? Theme.bg : Theme.text }
        MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
    }
    Rectangle {
        width: 40; height: 40; radius: 20; color: Theme.fade(back.containsMouse ? 0.18 : 0.08)
        Icon { anchors.centerIn: parent; name: "arrow"; rotation: 180 }
        MouseArea { id: back; anchors.fill: parent; hoverEnabled: true; onClicked: w.stage.back() }
    }
    T { x: 54; y: 9; text: "Мережі"; font { pixelSize: 16; bold: true } }
    Row {
        anchors.right: parent.right; spacing: 8
        Pill { visible: w.pages > 1; label: "Ще ›"; onClicked: w.page = (w.page + 1) % w.pages }
        Pill { label: "Демо"; on: w.stage.demo; onClicked: { w.stage.demo = !w.stage.demo; w.stage.asking = ""; if (!w.stage.demo) w.stage.rescan() } }
        Pill { label: "Пошук"; onClicked: w.stage.rescan() }
    }

    Rectangle {
        visible: w.stage.asking !== ""
        x: 230; y: 384; width: 420; height: 44; radius: 22; color: Theme.fade(0.1)
        T { x: 18; width: 384; anchors.verticalCenter: parent.verticalCenter; visible: !pw.text; opacity: 0.5; text: "Пароль для " + w.stage.asking + ", потім Enter" }
        TextInput {
            id: pw
            anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
            verticalAlignment: TextInput.AlignVCenter; clip: true; echoMode: TextInput.Password; color: Theme.text; font.pixelSize: 14
            onVisibleChanged: { text = ""; if (visible) forceActiveFocus(); else w.forceActiveFocus() }
            onAccepted: {
                const n = w.stage.asking
                w.stage.asking = ""; w.pending = n; calm.restart()
                if (w.stage.demo) w.stage.fakeToggle(n); else w.stage.run(["device", "wifi", "connect", n, "password", text], n, true)
            }
        }
    }
}
