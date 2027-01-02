import QtQuick

// клавіші й миша намальованими кнопками
Row {
    id: r
    property var cfg
    property string keys
    property string mouse
    property bool hot: false        // клавіші по черзі натискаються
    property int size: 12
    readonly property var names: ({ comma: L.t(", Б"), period: L.t(". Ю"), Print: "PrtSc", Return: "Enter", Escape: "Esc", SPACE: L.t("пробіл"), left: "←", right: "→", up: "↑", down: "↓" })
    spacing: 5
    onHotChanged: if (!hot) at = -1
    property int at: -1
    Timer { interval: 260; repeat: true; triggeredOnStart: true; running: r.hot && r.visible; onTriggered: r.at = (r.at + 1) % (reps.count + 3) }
    Repeater {
        id: reps
        model: r.keys ? r.keys.split(" + ") : []
        Rectangle {
            id: cap
            required property string modelData
            required property int index
            readonly property bool down: r.hot && r.at >= index
            width: Math.max(height, t.implicitWidth + 18); height: r.size * 2.4; radius: 9
            color: down ? r.cfg.color1 : Theme.fade(0.1); Behavior on color { ColorAnimation { duration: 140 } }
            border { width: 1; color: Theme.fade(0.2) }
            // нижній край, як у справжньої клавіші
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 7; rightMargin: 7; bottomMargin: 2 } height: 2; radius: 1; color: Theme.fade(cap.down ? 0 : 0.22) }
            transform: Translate { y: cap.down ? 2 : 0; Behavior on y { NumberAnimation { duration: 140 } } }
            T { id: t; anchors.centerIn: parent; text: r.names[cap.modelData] ?? cap.modelData; color: cap.down ? Theme.bg : Theme.text; font { pixelSize: r.size; bold: true } }
        }
    }
    Rectangle {
        visible: r.mouse !== ""; width: mt.implicitWidth + 40; height: r.size * 2.4; radius: height / 2; color: Qt.alpha(r.cfg.color1, r.hot ? 0.34 : 0.18); Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        Rectangle { x: 11; anchors.verticalCenter: parent.verticalCenter; width: 11; height: 16; radius: 5.5; color: "transparent"; border { width: 1.6; color: r.cfg.color1 }
            Rectangle { x: 4.5; y: 3; width: 2; height: 4; radius: 1; color: r.cfg.color1 } }
        T { id: mt; x: 29; anchors.verticalCenter: parent.verticalCenter; text: r.mouse; font { pixelSize: r.size; bold: true } }
    }
}
