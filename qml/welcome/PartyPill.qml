import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.qml.core

// поки грає «Щедрик», унизу екрана кнопка, якою його вимкнути. Під час відліку й удару ховається
PanelWindow {
    id: w
    property var cfg
    property color skin
    property bool lit: false
    readonly property bool want: Party.playing && (Party.keep || Party.age > Party.shy)
    onWantChanged: if (want) lit = true
    screen: Screens.home
    visible: lit
    anchors { bottom: true }
    margins { bottom: 96 }
    implicitWidth: 300; implicitHeight: 60
    exclusiveZone: Screens.over
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom       // на столі, як віджети: під вікнами
    mask: Region { x: pill.x; y: pill.y; width: pill.width; height: pill.height }
    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: row.width + 40; height: 44; radius: 22
        color: Qt.alpha(w.skin, 1); border { width: 1; color: Theme.fade(0.12) }
        opacity: w.want ? 1 : 0; scale: m.pressed ? 0.95 : w.want ? 1 : 0.85
        Behavior on opacity { NumberAnimation { duration: 260 * Load.k; onRunningChanged: if (!running && !w.want) w.lit = false } }
        Behavior on scale { NumberAnimation { duration: 320 * Load.k; easing.type: Load.back } }
        Row {
            id: row
            anchors.centerIn: parent; spacing: 12
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 3; height: 16
                Repeater {
                    model: 4
                    Rectangle {
                        id: bar
                        required property int index
                        width: 3; height: 16; radius: 1.5; color: w.cfg.color1; transformOrigin: Item.Bottom; scale: 1
                        transform: Scale { id: sc; origin.y: 16; yScale: 0.4 }
                        SequentialAnimation {
                            running: w.want; loops: Animation.Infinite; paused: running && Load.heavy
                            NumberAnimation { target: sc; property: "yScale"; to: 1; duration: 260 + bar.index * 70; easing.type: Easing.InOutSine }
                            NumberAnimation { target: sc; property: "yScale"; to: 0.3; duration: 300 + bar.index * 50; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
            T { anchors.verticalCenter: parent.verticalCenter; text: L.t("Вимкнути музику"); font { pixelSize: 14; bold: true } }
        }
        MouseArea { id: m; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Party.off() }
    }
}
