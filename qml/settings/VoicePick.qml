import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// голоси ШІ: клац вибирає й одразу дає послухати. Кожен ШІ говорить голосом зі свого ряду
Item {
    id: p
    property var cfg
    signal changed(string key, var value)
    property bool here: false        // голоси на цьому комп'ютері є
    property string playing: ""      // цей готується або грає
    property bool heard: false       // звук уже пішов
    property string note: ""
    readonly property int tall: 66 + col.height + (note ? 30 : 0) + 12
    readonly property var rows: [
        ["gemini", "aiTone", "Gemini", L.t("Для розмов із Gemini"), [["Kore", "Kore", 0], ["Aoede", "Aoede", 0], ["Leda", "Leda", 0], ["Zephyr", "Zephyr", 0], ["Puck", "Puck", 1], ["Charon", "Charon", 1], ["Fenrir", "Fenrir", 1], ["Orus", "Orus", 1]]],
        ["openai", "aiToneOpen", "OpenAI", L.t("Для розмов із ChatGPT"), [["coral", "Coral", 0], ["nova", "Nova", 0], ["shimmer", "Shimmer", 0], ["sage", "Sage", 0], ["ash", "Ash", 1], ["echo", "Echo", 1], ["onyx", "Onyx", 1], ["verse", "Verse", 1]]],
        ["here", "aiToneHere", L.t("На цьому комп’ютері"), L.t("Для Claude й Ollama, українською, без інтернету"), [["lada", L.t("Лада"), 0], ["tetiana", L.t("Тетяна"), 0], ["mykyta", L.t("Микита"), 1]]]
    ].filter(r => r[0] !== "here" || here)
    width: 776; height: tall
    Component.onDestruction: say.running = false

    Process { running: true; command: ["python3", Quickshell.shellPath("scripts/say.py"), "--check"]; onExited: code => p.here = code === 0 }
    function play(kind, name) {
        note = ""
        const again = playing === kind + name
        say.running = false; playing = ""; heard = false
        if (again) return
        playing = kind + name; next.what = [kind, name]; next.restart()
    }
    // попередній голос має замовкнути
    Timer { id: next; property var what: ["", ""]; interval: 60; onTriggered: { if (say.running) { restart(); return } say.command = ["python3", Quickshell.shellPath("scripts/say.py"), "--try", what[0], what[1], Tongue.of(p.cfg)]; say.running = true } }
    Process {
        id: say
        stdout: SplitParser { onRead: l => { if (l === "on") p.heard = true } }
        onExited: code => {
            if (p.playing && !next.running) p.note = code === 3 ? L.t("Вибрано. Щоб послухати, спершу додай ключ цього ШІ в його чаті") : code === 1 ? L.t("Вибрано, але послухати не вийшло: сервіс не відповів") : code === 4 ? L.t("Цього голосу на комп’ютері немає") : ""
            if (!next.running) { p.playing = ""; p.heard = false }
        }
    }

    Column {
        id: col
        y: 64; spacing: 12
        Repeater {
            model: p.rows
            Column {
                id: row
                required property var modelData
                spacing: 7
                Row { spacing: 8; T { id: nm; text: row.modelData[2]; font { pixelSize: 13; bold: true } } T { anchors.baseline: nm.baseline; text: row.modelData[3]; font.pixelSize: 11; opacity: 0.55 } }
                Row {
                    spacing: 6
                    Repeater {
                        model: row.modelData[4]
                        Rectangle {
                            id: chip
                            required property var modelData
                            readonly property bool on: p.cfg[row.modelData[1]] === modelData[0]
                            readonly property bool mine: p.playing === row.modelData[0] + modelData[0]
                            readonly property bool live: mine && p.heard
                            readonly property bool wait: mine && !p.heard
                            readonly property color ink: on ? Theme.bg : Theme.text
                            width: 91; height: 38; radius: 19; color: on ? p.cfg.color1 : m.containsMouse ? Theme.fade(0.16) : Theme.fade(0.08)
                            scale: m.pressed ? 0.93 : 1
                            Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                            Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                            Row {
                                anchors.centerIn: parent; spacing: 6
                                Item {
                                    width: 12; height: 16; anchors.verticalCenter: parent.verticalCenter
                                    T { visible: !chip.mine; anchors.centerIn: parent; text: chip.modelData[2] ? "♂" : "♀"; color: chip.ink; font.pixelSize: 13; opacity: 0.6 }
                                    // голос ще готується: кільце крутиться
                                    Icon { visible: chip.wait; anchors.centerIn: parent; width: 14; height: 14; name: "restart"; tint: chip.ink; RotationAnimation on rotation { running: chip.wait && p.visible; from: 0; to: 360; duration: 900; loops: Animation.Infinite } }
                                    Row {
                                        visible: chip.live; anchors.centerIn: parent; spacing: 2
                                        Repeater { model: 3
                                            Rectangle {
                                                id: bar
                                                required property int index
                                                width: 2.5; height: 5; radius: 1.25; color: chip.ink; anchors.verticalCenter: parent.verticalCenter
                                                SequentialAnimation on height { running: chip.live && p.visible; loops: Animation.Infinite
                                                    PauseAnimation { duration: bar.index * 90 } NumberAnimation { to: 14; duration: 220; easing.type: Easing.InOutSine } NumberAnimation { to: 5; duration: 260; easing.type: Easing.InOutSine } }
                                            } }
                                    }
                                }
                                T { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData[1]; color: chip.ink; font { pixelSize: 13; bold: chip.on } }
                            }
                            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!chip.on) p.changed(row.modelData[1], chip.modelData[0]); p.play(row.modelData[0], chip.modelData[0]) } }
                        }
                    }
                }
            }
        }
    }
    T { visible: p.note !== ""; x: 4; y: col.y + col.height + 12; width: 760; text: p.note; font.pixelSize: 12; color: p.cfg.color1 }
}
