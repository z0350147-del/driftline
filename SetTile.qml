import QtQuick
import Quickshell.Widgets

// картка набору: маленький екран зі справжніми віджетами
Rectangle {
    id: t
    property var cfg
    property var s
    property var h
    property var set
    property bool lock: false
    property int index: 0
    signal picked()
    readonly property var fake: ({ lockLook: set.look, lockClock: true, lockWidgets: [] })
    width: 218; height: 172; radius: 22; color: m.containsMouse ? "#2c2c2e" : "#1c1c1e"
    Behavior on color { ColorAnimation { duration: 160 } }
    transform: Appear { delay: t.index * 50; from: 30 }
    scale: m.pressed ? 0.96 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
    ClippingRectangle {
        x: 9; y: 9; width: 200; height: 112.5; radius: 14; color: "#0d0b14"
        Thumb { anchors.fill: parent; path: (t.lock && t.cfg.lockWall) || t.cfg.wallpaper }
        Rectangle { anchors.fill: parent; color: "#0d0b14"; opacity: t.lock ? 0.45 : 0.15 }
        Item {
            width: 1920; height: 1080; scale: 200 / 1920; transformOrigin: Item.TopLeft
            Loader { anchors.fill: parent; active: t.lock; sourceComponent: LockParts { src: t.fake; cfg: t.cfg; s: t.s; live: false } }
            Repeater { model: WidgetSets.build(t.lock ? t.set.lock : t.set.desk, 1920, 1080)
                WidgetFace { required property var modelData; x: modelData.x; y: modelData.y; cfg: t.cfg; s: t.s; h: t.h; d: modelData; live: false; enabled: false } }
        }
    }
    Text { width: 218; y: 128; horizontalAlignment: Text.AlignHCenter; text: t.set.name; color: "#ffffff"; font { pixelSize: 13; bold: true } }
    Text { x: 6; width: 206; y: 147; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: t.set.sub; color: "#99ffffff"; font.pixelSize: 11 }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); t.picked() } }
}
