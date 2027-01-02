import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs.qml.core
import qs.qml.lock

// зменшений екран блокування: пароль сам себе набирає у вибраному вигляді, тож видно, які будуть символи.
// Клацнули по полю: можна набирати самому. Це лише проба, набране нікуди не йде й не зберігається
ClippingRectangle {
    id: p
    property var cfg
    radius: 24; color: "#141019"
    readonly property color a: cfg.color1
    readonly property string look: cfg.lockPass ?? "shapes"
    onLookChanged: at = 0
    // ── проба ──
    property bool hand: false        // набирає людина
    property string state2: ""       // busy, good, bad
    property bool peek: false
    readonly property bool lit: hand ? try_.text !== "" : beat > 1
    readonly property string hint: !hand ? L.t("Клацни по полю й набери що завгодно: побачиш, як це виглядатиме") : state2 === "good" ? L.t("Отак відчиниться екран") : state2 === "bad" ? L.t("А так виглядає неправильний пароль")
        : try_.text === "" ? L.t("Набирай. Це проба: пароль не перевіряється й не зберігається") : L.t("Enter: відчинити. До 4 символів: показати помилку")
    function take() { hand = true; try_.forceActiveFocus() }
    function enter() { if (state2 || !try_.text) return; state2 = "busy"; judge.restart() }
    function leave() { try_.text = ""; state2 = ""; hand = false; at = 0; judge.stop(); calm.stop() }
    Timer { id: judge; interval: 900; onTriggered: { p.state2 = try_.length < 4 ? "bad" : "good"; calm.restart() } }
    Timer { id: calm; interval: 1500; onTriggered: { try_.text = ""; p.state2 = "" } }
    onVisibleChanged: if (!visible) leave()
    // набрав, перевірка, раз пустило, раз ні
    property int at: 0
    readonly property int beat: at % 34
    readonly property bool fail: at >= 34
    readonly property bool over: beat > 21 && beat < 29
    Timer { interval: 170; repeat: true; running: p.visible && !p.hand; onTriggered: p.at = (p.at + 1) % 68 }

    Image { id: bg; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; source: Thumbs.url(p.cfg.lockWall || p.cfg.wallpaper) }
    MultiEffect { anchors.fill: parent; source: bg; autoPaddingEnabled: false; blurEnabled: true; blurMax: 40; blur: p.cfg.lockBlur ?? 0.8 }
    Rectangle { anchors.fill: parent; color: "#07060b"; opacity: 0.12 + 0.45 * (p.cfg.lockDim ?? 1); Behavior on opacity { NumberAnimation { duration: 200 * Load.k } } }
    component W: Text { color: "#ffffff"; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 12 }

    W { anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: "12:45"; font { pixelSize: 34; weight: Font.Light; letterSpacing: 2 } }
    ClippingRectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: 52; width: 48; height: 48; radius: 24; color: "#1a1426"
        W { anchors.centerIn: parent; text: String(p.cfg.nick || Quickshell.env("USER")).charAt(0).toUpperCase(); font.pixelSize: 20 }
        Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 160; source: Thumbs.url(p.cfg.avatar) }
    }
    Rectangle {
        id: field
        anchors.horizontalCenter: parent.horizontalCenter; y: 110; width: 400; height: 54; radius: 27; color: "#b30d0b14"
        border { width: 1.5; color: p.hand ? p.state2 === "bad" ? "#ff5a6a" : p.state2 === "good" ? "#6ee7a8" : p.a : p.over ? p.fail ? "#ff5a6a" : "#6ee7a8" : p.beat > 1 ? p.a : "#40ffffff" } Behavior on border.color { ColorAnimation { duration: 200 * Load.k } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: p.take() }
        TextInput {
            font.family: Theme.face
            id: try_
            KeySound {}
            width: 1; height: 1; opacity: 0; maximumLength: 40; readOnly: p.state2 !== ""; echoMode: TextInput.Password; inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
            onActiveFocusChanged: if (activeFocus) p.hand = true; else if (p.hand) p.leave()
            Keys.onReturnPressed: p.enter()
            Keys.onEnterPressed: p.enter()
            Keys.onEscapePressed: p.leave()
        }
        Rectangle { x: 7; y: 7; width: 40; height: 40; radius: 20; color: p.peek ? p.a : em.containsMouse ? "#2bffffff" : "#14ffffff"; Icon { anchors.centerIn: parent; width: 18; height: 18; name: "eye"; tint: p.peek ? "#0d0b14" : "#ffffff" }
            MouseArea { id: em; anchors.fill: parent; hoverEnabled: true; onPressed: { p.take(); p.peek = true } onReleased: p.peek = false; onCanceled: p.peek = false } }
        Rectangle { x: parent.width - 47; y: 7; width: 40; height: 40; radius: 20; color: p.lit ? p.a : "#14ffffff"; MouseArea { anchors.fill: parent; onClicked: { p.take(); p.enter() } } Behavior on color { ColorAnimation { duration: 200 * Load.k } } Icon { anchors.centerIn: parent; width: 18; height: 18; name: "arrow"; tint: p.lit ? "#0d0b14" : "#ffffff" } }
        W { anchors.centerIn: parent; text: L.t("Пароль"); font.pixelSize: 14; opacity: (p.hand ? try_.text === "" : p.beat < 2 || p.beat > 29) ? 0.5 : 0; Behavior on opacity { NumberAnimation { duration: 160 * Load.k } } }
        W { visible: p.peek; anchors.centerIn: parent; width: Math.min(implicitWidth, 290); text: try_.text; font { pixelSize: 16; letterSpacing: 2 } }
        LockInput {
            visible: !p.peek
            anchors.centerIn: parent; width: 400; height: 72; scale: 0.72
            look: p.look; a: p.a; b: LockKit.second(p.a)
            length: p.hand ? try_.length : p.beat < 2 || p.beat > 21 ? 0 : Math.min(9, p.beat - 1)
            busy: p.hand ? p.state2 === "busy" : p.beat > 15 && p.beat <= 21; good: p.hand ? p.state2 === "good" : !p.fail && p.over; bad: p.hand ? p.state2 === "bad" : p.fail && p.over
        }
    }
    W { anchors.horizontalCenter: parent.horizontalCenter; y: 169; text: p.hint; font.pixelSize: 11; opacity: 0.85 }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; y: 190; spacing: 8
        Repeater {
            model: [["lock", L.t("Блокується"), p.cfg.lockMin], ["sun", L.t("Екран гасне"), p.cfg.screenMin], ["moon", L.t("Засинає"), p.cfg.sleepMin]]
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool on: modelData[2] > 0
                width: line.width + 24; height: 28; radius: 14; color: "#b30d0b14"; opacity: on ? 1 : 0.65
                Row {
                    id: line
                    anchors.centerIn: parent; spacing: 7
                    Icon { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; name: chip.modelData[0]; tint: chip.on ? p.a : "#ffffff" }
                    W { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData[1] + ": " + (chip.on ? L.t("через ") + chip.modelData[2] + L.t(" хв") : L.t("сам ніколи")) }
                }
            }
        }
    }
}
