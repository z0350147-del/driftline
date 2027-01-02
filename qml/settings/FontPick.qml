import QtQuick
import qs.qml.core

// шрифт панелі: кожна картка написана своїм шрифтом
Item {
    id: p
    property var cfg
    signal picked(string key)
    readonly property int tall: 64 + Math.ceil(Theme.faces.length / 4) * 74
    width: 776; height: tall
    Flow {
        y: 64; width: parent.width; spacing: 8
        Repeater {
            model: Theme.faces
            Rectangle {
                id: f
                required property var modelData
                readonly property bool on: (p.cfg.face || "") === modelData[0]
                width: 188; height: 66; radius: 18; color: on ? p.cfg.color1 : m.containsMouse ? Theme.fade(0.14) : Theme.fade(0.07)
                scale: m.pressed ? 0.95 : 1
                Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                Behavior on scale { NumberAnimation { duration: 220 * Load.k; easing.type: Load.back } }
                FontLoader { id: own; source: Theme.cut(f.modelData[0], false) }
                FontLoader { source: Theme.cut(f.modelData[0], true) }
                readonly property string fam: modelData[0] ? own.name : Qt.application.font.family
                T { x: 16; y: 10; width: parent.width - 32; text: f.modelData[1]; color: f.on ? Theme.bg : Theme.text; font { family: f.fam; pixelSize: 17; bold: true } }
                T { x: 16; y: 37; width: parent.width - 32; text: L.t("Привіт") + " 12:45"; color: f.on ? Theme.bg : Theme.text; opacity: 0.65; font { family: f.fam; pixelSize: 13 } }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); p.picked(f.modelData[0]) } }
            }
        }
    }
}
