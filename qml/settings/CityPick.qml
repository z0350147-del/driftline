import Quickshell.Io
import QtQuick
import qs.qml.core

// місто для погоди: пишеш назву, клацаєш на знайдене
Item {
    id: c
    property var cfg
    property var found: []
    property string note: ""
    readonly property int tall: 118 + found.length * 46 + (note ? 26 : 0)
    signal picked(var place)
    width: 776; height: tall
    function look() { if (field.text.trim().length > 1) { ask.running = false; ask.running = true } else { found = []; note = "" } }
    Timer { id: wait; interval: 450; onTriggered: c.look() }
    Process {
        id: ask
        command: ["curl", "-sf", "--max-time", "10", "https://geocoding-api.open-meteo.com/v1/search?count=5&format=json&language=" + c.cfg.lang + "&name=" + encodeURIComponent(field.text.trim())]
        stdout: StdioCollector { id: heard }
        onExited: code => {
            if (code === 15 || field.text.trim().length < 2) return
            try { c.found = JSON.parse(heard.text).results ?? []; c.note = c.found.length ? "" : L.t("Нічого не знайдено") }
            catch (e) { c.found = []; c.note = L.t("Не вдалося завантажити. Перевір мережу") }
        }
    }
    Rectangle {
        y: 62; width: 776; height: 42; radius: 14; color: Theme.fade(field.activeFocus ? 0.14 : 0.08)
        TextInput {
            font.family: Theme.face
            KeySound {}
            id: field
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
            verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; font.pixelSize: 14; maximumLength: 60; selectByMouse: true
            onTextEdited: wait.restart()
            onAccepted: { wait.stop(); if (c.found.length) c.take(c.found[0]); else c.look() }
            T { anchors.verticalCenter: parent.verticalCenter; visible: !field.text; opacity: 0.5; text: L.t("Почни писати назву міста") }
        }
    }
    function take(p) { Sfx.pick(); picked({ city: p.name, lat: p.latitude, lon: p.longitude }); field.text = ""; found = []; note = ""; field.focus = false }
    T { visible: c.note !== ""; x: 16; y: 112; text: c.note; opacity: 0.65 }
    Column {
        y: 112; spacing: 4
        Repeater {
            model: c.found
            Rectangle {
                id: row
                required property var modelData
                width: 776; height: 42; radius: 14; color: Theme.fade(m.containsMouse ? 0.14 : 0.05)
                T { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 740; textFormat: Text.PlainText; text: [row.modelData.name, row.modelData.admin1, row.modelData.country].filter((x, i, a) => x && a.indexOf(x) === i).join(", ") }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: c.take(row.modelData) }
            }
        }
    }
}
