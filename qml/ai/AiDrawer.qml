import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs.qml.core

// чат зі ШІ з лівого краю: зачіпка і вікно — одне желейне тіло.
// кути тверді, а правий край — одна пружна дуга: відстає від руху й легенько коливається
Scope {
    id: d
    property var cfg
    property var s
    property var screen
    property bool may: true         // не на весь екран і не під час запуску
    readonly property bool open: s.aiSide === screen.name
    property real k: 0              // наскільки витягнуто вікно: 0..1
    readonly property bool gripOn: cfg.aiGrip
    property bool noted: false      // пояснення після того, як зачіпку прибрали
    onGripOnChanged: { if (gripOn) noted = false; zone.wake() }

    function show() { s.open = false; s.aiSide = screen.name }
    function hide() { if (open) s.aiSide = "" }
    onMayChanged: if (!may) hide()
    onOpenChanged: {
        Sfx.panel(open)
        zone.wake()
        if (!open) { noted = false; return }
        grab.restart()
        body.active = true
        Qt.callLater(() => { box.forceActiveFocus(); body.item?.land() })
    }
    Component.onCompleted: { if (open) body.active = true; zone.reset() }

    PanelWindow {
        id: win
        screen: d.screen
        visible: d.may && (d.gripOn || d.open || d.k > 0.001)
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: Screens.over
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        // вікно живе, доки його не закриють: клавіатуру забирає лише на мить відкриття, далі — за кліком
        WlrLayershell.keyboardFocus: !d.open || (Ai.busy && !Ai.asking) ? WlrKeyboardFocus.None : grab.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
        // клацання повз вікно доходять до програм; закрите ловить курсор лише краєм і краплею
        mask: Region {
            item: d.open ? zone : strip
            Region { item: bulge }
        }

        Item {
            id: zone
            readonly property real fit: Math.min(1, (win.width - 20) / 908)
            readonly property real w: 908 * fit
            readonly property real h: 408 * fit
            readonly property real r: 46 * fit
            readonly property real shut: -3              // правий край схованого вікна
            readonly property real out: w + 10           // і відкритого
            y: Math.max(56, Math.round(parent.height * 0.3 - h / 2))
            width: w + 10; height: h
            onWChanged: reset()

            // ---- фізика ----
            // кути вікна тверді; правий край — одна плавна дуга, яка відстає від руху й пружинить
            property real base: shut                     // положення тіла
            property real bv: 0
            property real bend: 0                        // прогин краю
            property real ev: 0
            property real py: h / 2                      // висота вершини дуги та краплі
            property real pv: 0
            property real amp: 13                        // крапля-зачіпка
            property real av: 0
            property bool pulling: false
            property real goal: 0                        // куди рука тягне край
            property real hy: h / 2                      // висота курсора

            // те, що малюється
            property real tip: shut + 13
            property real lx: shut - w
            property string outline: ""

            readonly property bool near: grip.containsMouse || grip.pressed
            function clamp(v, a, b) { return Math.max(a, Math.min(b, v)) }
            // крапля живе лише біля схованого вікна — на витягнутому її нема
            function wantAmp() { return !d.gripOn || d.open || pulling || base > 40 ? 0 : near ? 36 : 13 }
            function wantY() { return near ? clamp(hy, h * 0.3, h * 0.7) : h / 2 }
            function wantBase() {
                if (!pulling) return d.open ? out : shut
                // далі відкритого тягнеться туго й недалеко, лівіше схованого — ніяк
                return goal > out ? out + Math.min(16, (goal - out) * 0.1) : Math.max(shut, goal)
            }
            function wantBend() { return clamp(-bv * 0.01, -12, 14) + (pulling ? clamp((goal - base) * 0.2, 0, 8) : 0) }
            // горб із пласкими краями й вершиною на висоті c: без зламів на стиках
            function hump(y, a, b, c) {
                if (y <= a || y >= b) return 0
                return 0.5 - 0.5 * Math.cos(Math.PI * (y < c ? (y - a) / (c - a) : (b - y) / (b - c)))
            }
            function at(y) {
                const half = Math.min(84, py - r, h - r - py)
                const drop = amp * clamp(1 - (base - shut) / 90, 0, 1)
                return base + bend * hump(y, r, h - r, py) + drop * hump(y, py - half, py + half, py)
            }
            function reset() {
                base = d.open ? out : shut; bv = 0; bend = 0; ev = 0; py = h / 2; pv = 0; amp = d.open ? 0 : 13; av = 0
                draw()
            }
            function wake() { if (outline) sim.running = true }
            onNearChanged: wake()
            onHyChanged: wake()
            onGoalChanged: wake()

            function step(dt) {
                bv += ((pulling ? 260 : 210) * (wantBase() - base) - (pulling ? 33 : 27) * bv) * dt
                base += bv * dt
                ev += (240 * (wantBend() - bend) - 17 * ev) * dt
                bend = clamp(bend + ev * dt, -12, 18)
                pv += (170 * (wantY() - py) - 24 * pv) * dt
                py += pv * dt
                av += (260 * (wantAmp() - amp) - 29 * av) * dt
                amp += av * dt
            }
            function calm() {
                return Math.abs(bv) < 2 && Math.abs(base - wantBase()) < 0.3 && Math.abs(ev) < 2 && Math.abs(bend - wantBend()) < 0.2
                    && Math.abs(av) < 1 && Math.abs(amp - wantAmp()) < 0.3 && Math.abs(pv) < 2 && Math.abs(py - wantY()) < 0.5
            }
            function draw() {
                const n = 48, left = base - w, s = -bend * 0.25
                const f = v => v.toFixed(2)
                let p = `M ${f(left + r)} 0 C ${f(left + w * 0.35)} ${f(s)} ${f(left + w * 0.65)} ${f(s)} ${f(base - r)} 0 C ${f(base - r * 0.45)} 0 ${f(base)} ${f(r * 0.45)} ${f(base)} ${f(r)}`
                for (let j = 1; j <= n; j++) {
                    const y = r + (h - 2 * r) * j / n
                    p += ` L ${f(at(y))} ${f(y)}`
                }
                p += ` C ${f(base)} ${f(h - r * 0.45)} ${f(base - r * 0.45)} ${f(h)} ${f(base - r)} ${f(h)} C ${f(left + w * 0.65)} ${f(h - s)} ${f(left + w * 0.35)} ${f(h - s)} ${f(left + r)} ${f(h)}`
                p += ` Q ${f(left)} ${f(h)} ${f(left)} ${f(h - r)} L ${f(left)} ${f(r)} Q ${f(left)} 0 ${f(left + r)} 0 Z`
                outline = p
                lx = left
                tip = at(py)
                d.k = Math.max(0, (base - shut) / (out - shut))
            }
            FrameAnimation {
                id: sim
                onTriggered: {
                    let left = Math.min(frameTime, 1 / 30)
                    while (left > 0) { const dt = Math.min(left, 1 / 240); zone.step(dt); left -= dt }
                    if (zone.calm()) running = false
                    zone.draw()
                }
            }

            Item { id: strip; width: 4; height: zone.h }
            Item { id: bulge; x: Math.max(0, zone.base - 18); y: zone.py - 60; width: Math.max(18, zone.tip + 8 - x); height: 120 }

            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: d.s.skin
                    strokeColor: Qt.alpha(d.cfg.color1, zone.near ? 0.95 : 0.55); strokeWidth: 1.6
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: zone.outline }
                }
            }

            // вміст — тверде тіло: їде разом із вікном, не мнеться; желе лишається контуру
            Item {
                id: box
                x: Math.round(zone.lx)
                width: 908; height: 408
                visible: d.k > 0.001
                focus: true
                Keys.onEscapePressed: d.noted ? d.noted = false : d.hide()
                transform: Scale { xScale: zone.fit; yScale: zone.fit }
                MouseArea { anchors.fill: parent }
                Loader {
                    id: body
                    x: 14; y: 14; active: false
                    sourceComponent: AiTab { cfg: d.cfg; s: d.s; visible: d.k > 0.001; corner: 44; onGripRemoved: d.noted = true }
                }
                // хрестик — частина вікна, тож рухається разом із ним
                Rectangle {
                    x: 838; y: 28
                    width: 32; height: 32; radius: 16
                    color: cross.containsMouse ? Qt.lighter(d.cfg.color1, 1.15) : d.cfg.color1
                    scale: cross.pressed ? 0.9 : cross.containsMouse ? 1.08 : 1
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    T { anchors.centerIn: parent; text: "✕"; color: d.s.skin; font { pixelSize: 16; bold: true } }
                    MouseArea { id: cross; anchors.fill: parent; enabled: d.open; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.hide() }
                }
                // ще одне віконце поверх чату: куди поділась зачіпка і як її вернути
                Rectangle {
                    anchors { fill: parent; margins: 6 }
                    radius: zone.r - 6; color: Qt.rgba(0, 0, 0, 0.5)
                    opacity: d.noted ? 1 : 0; visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: d.noted = false; onWheel: e => {} }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 440; height: note.implicitHeight + 44; radius: 24
                        color: d.s.skin
                        border { width: 1.6; color: Qt.alpha(d.cfg.color1, 0.7) }
                        scale: d.noted ? 1 : 0.85
                        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                        MouseArea { anchors.fill: parent }
                        Column {
                            id: note
                            anchors.centerIn: parent; spacing: 14
                            T { width: 392; horizontalAlignment: Text.AlignHCenter; text: L.t("Зачіпку прибрано"); font { pixelSize: 18; bold: true } }
                            T { width: 392; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; opacity: 0.75; text: L.t("Після закриття вікна крапля біля краю більше не з’явиться. Увімкнути її знову можна в Налаштуваннях (Win + ,) → Головне меню → «Зачіпка ШІ збоку». ШІ й далі є в острові.") }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
                                Btn { width: 160; cfg: d.cfg; label: L.t("Повернути"); onClicked: { d.s.save("aiGrip", true); d.noted = false } }
                                Btn { width: 160; cfg: d.cfg; on: true; label: L.t("Зрозуміло"); onClicked: d.noted = false }
                            }
                        }
                    }
                }
            }

            // у спокої — риска, під курсором — іскра й стрілка «тягни», на відкритому вікні — ручка
            Rectangle {
                x: zone.tip - 7; y: zone.py - height / 2; width: 2.5; height: 24; radius: 1.25; color: d.cfg.color1
                opacity: zone.near || d.open ? 0 : 1 - d.k * 6
            }
            Icon {
                x: zone.tip - 36; y: zone.py - height / 2; width: 18; height: 18; name: "spark"; tint: d.cfg.color1
                opacity: zone.near && !d.open ? Math.max(0, 1 - d.k * 3) : 0
                rotation: d.k * 360
                Behavior on opacity { NumberAnimation { duration: 140 } }
            }
            T {
                x: zone.tip - 15; y: zone.py - height / 2; text: "›"; color: d.cfg.color1; font { pixelSize: 18; bold: true }
                visible: grip.containsMouse && !grip.pressed && !d.open && d.k < 0.1
                transform: Translate { id: nudge }
                SequentialAnimation {
                    running: grip.containsMouse && !grip.pressed && !d.open; loops: Animation.Infinite
                    NumberAnimation { target: nudge; property: "x"; from: 0; to: 5; duration: 420; easing.type: Easing.OutSine }
                    NumberAnimation { target: nudge; property: "x"; to: 0; duration: 420; easing.type: Easing.InSine }
                }
            }
            Rectangle {
                x: zone.tip - 9 - width / 2; y: zone.py - height / 2
                width: zone.near ? 6 : 4; height: grip.pressed ? 90 : zone.near ? 76 : 54; radius: width / 2
                color: zone.near ? d.cfg.color1 : Theme.fade(0.22)
                opacity: d.gripOn ? Math.max(0, Math.min(1, d.k * 4 - 3)) : 0
                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 140 } }
                Behavior on color { ColorAnimation { duration: 160 } }
            }

            // один хват на все: закрите — біля краю екрана, відкрите — на правому боці вікна
            MouseArea {
                id: grip
                enabled: d.gripOn
                visible: d.gripOn
                x: d.open ? zone.out - 20 : 0
                width: d.open ? 34 : Math.max(18, Math.min(56, zone.tip + 8))
                height: zone.h
                hoverEnabled: true; preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property real from: 0
                property real held: 0      // відстань між курсором і краєм у мить захоплення: без стрибка
                function spot(e) { return mapToItem(zone, e.x, e.y) }
                onPressed: e => { const p = spot(e); zone.hy = p.y; from = p.x; held = zone.at(p.y) - p.x }
                onPositionChanged: e => {
                    const p = spot(e)
                    zone.hy = p.y
                    if (!pressed || (!zone.pulling && Math.abs(p.x - from) < 6)) return
                    // закрите вікно тягнеться в будь-який бік: хоч вправо, хоч вліво
                    zone.goal = d.open ? p.x + held : from + held + Math.abs(p.x - from)
                    zone.pulling = true; body.active = true
                    zone.wake()
                }
                onReleased: {
                    if (!zone.pulling) { if (!d.open) d.show(); else zone.ev += 180; zone.wake(); return }
                    // куди долетіло б із набраною швидкістю
                    const fly = zone.wantBase() + zone.bv * 0.12
                    zone.pulling = false
                    // вистачає й короткого потягу (~70 px)
                    const want = d.open ? fly > zone.out - 70 : fly > 70
                    if (want && !d.open) d.show()
                    else if (!want && d.open) d.hide()
                    zone.wake()
                }
                onCanceled: { zone.pulling = false; zone.wake() }
            }
        }
    }
    Timer { id: grab; interval: 250 }
}
