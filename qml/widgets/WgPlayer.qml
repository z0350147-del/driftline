import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.qml.core

Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var uk: L.loc
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    readonly property var p: s.player
    readonly property bool on: !!p?.isPlaying
    readonly property string title: Song.title(p) || L.t("Музика")
    readonly property string who: Song.artist(p) || (Song.title(p) ? "" : L.t("Нічого не грає"))
    readonly property real k: p && p.length > 0 ? Math.min(1, p.position / p.length) : 0
    Timer { interval: 1000; repeat: true; running: v.live && v.visible && v.on; onTriggered: v.p.positionChanged() }
    Loader { anchors.fill: parent; active: v.look === "block"; sourceComponent: WgBlock { p: v.p; accent: v.accent; on: v.on; title: v.title; who: v.who } }
    component Art: ClippingRectangle {
        color: Theme.fade(0.12)
        Icon { anchors.centerIn: parent; width: parent.width * 0.35; height: width; name: "note"; opacity: 0.6 }
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true; source: v.p?.trackArtUrl ?? "" }
    }
    component Keys_: Row {
        spacing: 10
        WgKey { icon: "prev"; onClicked: v.p?.previous() }
        WgKey { icon: v.on ? "pause" : "play"; on: true; tint: v.accent; onClicked: v.p?.togglePlaying() }
        WgKey { icon: "next"; onClicked: v.p?.next() }
    }
    Item {
        visible: v.look === "card"; anchors.fill: parent
        Art { x: 14; y: 14; width: 122; height: 122; radius: v.on ? 26 : 16; scale: v.on ? 1 : 0.93
            Behavior on scale { NumberAnimation { duration: 450 * Load.k; easing.type: Load.back } } Behavior on radius { NumberAnimation { duration: 450 * Load.k } } }
        T { x: 154; y: 18; width: 208; text: v.title; maximumLineCount: 1; font { pixelSize: 17; bold: true } }
        T { x: 154; y: 44; width: 208; text: v.who; maximumLineCount: 1; opacity: 0.65 }
        WgBar { x: 154; y: 72; width: 208; height: 6; tint: v.accent; value: v.k; live: v.on && v.live }
        Keys_ { x: 154; y: 92 }
    }
    Item {
        visible: v.look === "wide"; anchors.fill: parent
        Art { x: 16; y: 16; width: 140; height: 140; radius: v.on ? 30 : 20; scale: v.on ? 1 : 0.93
            Behavior on scale { NumberAnimation { duration: 450 * Load.k; easing.type: Load.back } } Behavior on radius { NumberAnimation { duration: 450 * Load.k } } }
        T { x: 180; y: 24; width: 436; text: v.title; maximumLineCount: 1; font { family: Theme.display; pixelSize: 24; weight: 700 } }
        T { x: 180; y: 60; width: 436; text: v.who; maximumLineCount: 1; opacity: 0.7; font.pixelSize: 16 }
        Keys_ { x: 180; y: 104 }
        WgBar { x: 334; y: 122; width: 282; height: 8; tint: v.accent; value: v.k; live: v.on && v.live }
    }
    Item {
        visible: v.look === "vinyl"; anchors.fill: parent
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: 16; width: 150; height: 150; radius: 75; color: "#101012"; border { width: 1; color: Theme.fade(0.2) }
            Repeater { model: 4; Rectangle { required property int index; anchors.centerIn: parent; width: 138 - index * 15; height: width; radius: width / 2; color: "transparent"; border { width: 1; color: "#24ffffff" } } }
            Art { anchors.centerIn: parent; width: 74; height: 74; radius: 37 }
            Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: "#101012" }
            RotationAnimation on rotation { from: 0; to: 360; duration: 5000; loops: Animation.Infinite; running: v.live && v.visible; paused: running && (!v.on || Load.heavy) }
        }
        // голка опускається, коли грає
        Rectangle { x: 184; y: 18; width: 5; height: 76; radius: 3; color: Theme.fade(0.7); transformOrigin: Item.Top; rotation: v.on ? 24 : 0; antialiasing: true; Behavior on rotation { NumberAnimation { duration: 700 * Load.k; easing.type: Load.back } } }
        T { x: 16; y: 176; width: 198; horizontalAlignment: Text.AlignHCenter; text: v.title; maximumLineCount: 1; font { pixelSize: 15; bold: true } }
        T { x: 16; y: 196; width: 198; horizontalAlignment: Text.AlignHCenter; text: v.who; maximumLineCount: 1; opacity: 0.65; font.pixelSize: 12 }
        Keys_ { anchors.horizontalCenter: parent.horizontalCenter; y: 224 }
    }
    Item {
        visible: v.look === "cover"; anchors.fill: parent
        Art { anchors.fill: parent; radius: 24
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.35; color: "transparent" } GradientStop { position: 1; color: "#e6000000" } } }
            T { x: 18; y: 148; width: 214; color: "#ffffff"; text: v.title; maximumLineCount: 1; font { pixelSize: 17; bold: true } }
            T { x: 18; y: 172; width: 214; color: "#ffffff"; text: v.who; maximumLineCount: 1; opacity: 0.75 }
            WgBar { x: 18; y: 204; width: 160; height: 6; tint: v.accent; value: v.k; live: v.on && v.live } }
        WgKey { x: 192; y: 190; icon: v.on ? "pause" : "play"; on: true; tint: v.accent; onClicked: v.p?.togglePlaying() }
    }
    Item {
        visible: v.look === "strip"; anchors.fill: parent
        Art { x: 12; y: 12; width: 56; height: 56; radius: 28; RotationAnimation on rotation { from: 0; to: 360; duration: 8000; loops: Animation.Infinite; running: v.live && v.visible; paused: running && (!v.on || Load.heavy) } }
        T { x: 82; y: 20; width: 190; text: v.title; maximumLineCount: 1; font.bold: true }
        T { x: 82; y: 40; width: 190; text: v.who; maximumLineCount: 1; opacity: 0.65; font.pixelSize: 12 }
        WgKey { x: 284; y: 19; icon: v.on ? "pause" : "play"; on: true; tint: v.accent; onClicked: v.p?.togglePlaying() }
    }
}
