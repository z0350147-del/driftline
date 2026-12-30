import QtQuick
import Quickshell.Widgets
import qs.qml.core

Item {
    id: tv
    property var cfg
    property var themes: []
    property string query
    signal picked(var theme)
    signal matugen()
    signal auto(bool on)

    // з якої теми починається кожна група (за порядком у themes.txt)
    readonly property var starts: ({
        "Obsidian": [L.t("Класичні темні"), "#8a8f98"], "PaperColor Light": [L.t("Світлі"), "#f2f2f2"],
        "Garnet": [L.t("Червоні"), "#f38ba8"], "Amber": [L.t("Янтарні та золоті"), "#f9c35c"],
        "Sphene": [L.t("Зелені"), "#8fd68a"], "Chrysocolla": [L.t("Бірюзові"), "#4fd0c0"],
        "Larimar": [L.t("Сині"), "#6f9cf5"], "Onyx": [L.t("Фіолетові та нічні"), "#b79cf7"],
        "Sugilite": [L.t("Рожеві"), "#f57fc8"]
    })
    readonly property var model_: {
        const groups = []
        let g = null
        for (const t of themes) {
            if (starts[t[0]] || !g) {
                const info = starts[t[0]] || [L.t("Знайдені"), "#8a8f98"]
                g = { title: info[0], dot: info[1], list: [] }
                groups.push(g)
            }
            g.list.push(t)
        }
        const rows = [], chips = []
        if (!query) rows.push({ type: "auto" })
        if (!query || "matugen".includes(query)) {
            chips.push({ title: "Matugen", dot: "", at: rows.length })
            rows.push({ type: "head", title: L.t("Зі шпалери"), count: 0 }, { type: "matu" })
        }
        for (const gr of groups) {
            chips.push({ title: gr.title, dot: gr.dot, at: rows.length })
            rows.push({ type: "head", title: gr.title, count: gr.list.length })
            for (let i = 0; i < gr.list.length; i += 4) rows.push({ type: "row", list: gr.list.slice(i, i + 4) })
        }
        return { rows: rows, chips: chips }
    }

    ListView {
        id: bar
        width: parent.width; height: 34; orientation: ListView.Horizontal; spacing: 6; clip: true
        model: tv.model_.chips
        delegate: Rectangle {
            required property var modelData
            width: label.implicitWidth + 40; height: 34; radius: 17
            color: Theme.fade(m.containsMouse ? 0.16 : 0.07)
            scale: m.pressed ? 0.92 : 1
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 150 } }
            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: parent.modelData.dot || tv.cfg.color1 }
            T { id: label; x: 28; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.title }
            MouseArea {
                id: m; anchors.fill: parent; hoverEnabled: true
                onClicked: {
                    Sfx.pick()
                    const from = list.contentY
                    list.positionViewAtIndex(parent.modelData.at, ListView.Beginning)
                    const to = list.contentY
                    jump.from = from; jump.to = to; jump.restart()
                }
            }
        }
        // колесо миші гортає групи вбік
        WheelHandler { onWheel: e => bar.contentX = Math.max(0, Math.min(Math.max(0, bar.contentWidth - bar.width), bar.contentX - e.angleDelta.y)) }
    }
    NumberAnimation { id: jump; target: list; property: "contentY"; duration: 450; easing.type: Easing.OutCubic }

    ListView {
        id: list
        y: 44; width: 808; height: parent.height - 44; clip: true; spacing: 8
        model: tv.model_.rows
        cacheBuffer: 600
        delegate: Item {
            id: row
            required property var modelData
            width: 808
            height: modelData.type === "head" ? 26 : modelData.type === "matu" ? 108 : 92

            AutoTheme { visible: row.modelData.type === "auto"; cfg: tv.cfg; onSwitched: on => tv.auto(on) }
            Row {
                visible: row.modelData.type === "head"
                x: 4; y: 4; spacing: 8
                T { text: row.modelData.title ?? ""; font { pixelSize: 15; bold: true } }
                T { visible: !!row.modelData.count; y: 2; text: row.modelData.count ?? ""; opacity: 0.45 }
            }

            ClippingRectangle {
                visible: row.modelData.type === "matu"
                width: 808; height: 108; radius: 24; color: tv.cfg.background
                Image {
                    anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900
                    source: row.modelData.type === "matu" && tv.cfg.wallpaper ? "file://" + encodeURI(tv.cfg.wallpaper) : ""
                    scale: mm.containsMouse ? 1.05 : 1
                    Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                }
                Rectangle { anchors.fill: parent; color: "#99000000" }
                T { x: 22; y: 24; text: "Matugen"; color: "#ffffff"; font { pixelSize: 24; bold: true } }
                T { x: 22; y: 62; text: tv.cfg.matugen ? L.t("Увімкнено: кольори беруться зі шпалери") : L.t("Клацни, щоб узяти кольори зі шпалери"); color: "#ddffffff" }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter; spacing: -10
                    Repeater {
                        model: [tv.cfg.color1, tv.cfg.textColor, "#" + tv.cfg.background.slice(-6)]
                        Rectangle { required property var modelData; width: 40; height: 40; radius: 20; color: modelData; border { width: 2; color: "#ffffff" } }
                    }
                }
                Rectangle { anchors.fill: parent; radius: 24; color: "transparent"; border { width: tv.cfg.matugen ? 3 : 0; color: tv.cfg.color1 } }
                MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); tv.matugen() } }
            }

            Row {
                spacing: 8
                Repeater {
                    model: row.modelData.list ?? []
                    Rectangle {
                        id: card
                        required property var modelData
                        required property int index
                        transform: Appear { from: 30; delay: card.index * 60 }
                        readonly property color acc: "#" + modelData[3]
                        readonly property color fg: "#" + modelData[2]
                        readonly property bool current: !tv.cfg.matugen && Qt.colorEqual(tv.cfg.color1, acc) && Qt.colorEqual(Theme.bg, "#" + modelData[1])
                        width: 196; height: 92; radius: 22; color: "#" + modelData[1]
                        border { width: current ? 3 : 1; color: current ? acc : Theme.fade(0.14) }
                        scale: a.pressed ? 0.93 : a.containsMouse ? 1.035 : 1
                        z: a.containsMouse ? 1 : 0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        // маленький острів у кольорах теми
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 12
                            width: a.containsMouse ? 164 : 132; height: 28; radius: 14
                            color: Qt.alpha(card.fg, 0.08); border { width: 1; color: card.acc }
                            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Rectangle { width: 20; height: 8; radius: 4; color: card.acc }
                                Rectangle { width: 8; height: 8; radius: 4; color: Qt.alpha(card.fg, 0.35) }
                                Rectangle { width: 8; height: 8; radius: 4; color: Qt.alpha(card.fg, 0.35) }
                                Item { width: 8; height: 1 }
                                Rectangle { width: 30; height: 8; radius: 4; color: card.fg }
                            }
                        }
                        T { x: 14; y: 58; width: 138; text: card.modelData[0]; color: card.fg; font { pixelSize: 13; bold: true } }
                        Rectangle {
                            x: 160; y: 56; width: 22; height: 22; radius: 11; color: card.acc
                            T { anchors.centerIn: parent; visible: card.current; text: "✓"; color: card.color; font.bold: true }
                        }
                        MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); tv.picked(card.modelData) } }
                    }
                }
            }
        }
    }
}
