import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// текст пісні: рядки, один поточний або з обкладинкою
Item {
    id: v
    property var cfg
    property var s
    property var h
    property var d
    property string look
    property bool live: true
    readonly property color accent: cfg.color1
    readonly property var kit: s.lyrics
    readonly property var p: s.player
    readonly property bool shown: live && visible
    onShownChanged: kit?.use(v, shown)
    Component.onCompleted: kit?.use(v, shown)
    Component.onDestruction: kit?.use(v, false)
    readonly property bool found: !!kit?.found
    readonly property int row: kit?.current ?? -1
    readonly property string status: kit?.status || (found ? "" : L.t("Нічого не грає"))
    function line(i) { return kit?.lines[i]?.text ?? "" }

    // рядок, що змінюється м'яко: старий пливе вгору, новий знизу
    component Verse: Item {
        id: ve
        property string text
        property int size: 22
        property color ink: Theme.text
        property int rows: 2
        property bool middle: false
        property string seen: ""
        Component.onCompleted: seen = text
        onTextChanged: if (v.shown) swap.restart(); else { swap.stop(); seen = text; vt.y = 0; vt.opacity = 1 }
        Text {
            id: vt
            width: ve.width; height: ve.height; text: ve.seen; textFormat: Text.PlainText; color: ve.ink; wrapMode: Text.Wrap; maximumLineCount: ve.rows; elide: Text.ElideRight
            horizontalAlignment: ve.middle ? Text.AlignHCenter : Text.AlignLeft; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.Fit; minimumPixelSize: 12; font { pixelSize: ve.size; bold: true }
        }
        SequentialAnimation {
            id: swap
            ParallelAnimation { NumberAnimation { target: vt; property: "opacity"; to: 0; duration: 110 } NumberAnimation { target: vt; property: "y"; to: -14; duration: 120; easing.type: Easing.InCubic } }
            ScriptAction { script: { ve.seen = ve.text; vt.y = 18 } }
            ParallelAnimation { NumberAnimation { target: vt; property: "opacity"; to: 1; duration: 220 } NumberAnimation { target: vt; property: "y"; to: 0; duration: 340; easing.type: Easing.OutCubic } }
        }
    }
    component Empty: Column {
        visible: !v.found; spacing: 8
        Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 28; height: 28; name: "note"; tint: v.accent }
        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: v.status; wrapMode: Text.Wrap; opacity: 0.75 }
        T { visible: text !== ""; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Song.title(v.p); maximumLineCount: 1; opacity: 0.5; font.pixelSize: 12 }
    }

    Item {
        visible: v.look === "lines"; anchors.fill: parent
        ListView {
            id: list
            anchors { fill: parent; margins: 18 }
            clip: true; interactive: false; spacing: 6; visible: v.found
            model: v.look === "lines" ? v.kit?.lines ?? [] : []
            currentIndex: v.row
            preferredHighlightBegin: height * 0.36; preferredHighlightEnd: height * 0.36 + 34; highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: 520; highlightMoveVelocity: -1
            delegate: Text {
                required property var modelData
                required property int index
                readonly property bool now: v.row === index
                readonly property bool sure: now && !!v.kit?.synced
                width: list.width; text: modelData.text; textFormat: Text.PlainText; wrapMode: Text.Wrap; font { pixelSize: 19; bold: true }
                color: sure ? v.accent : Theme.text; opacity: now ? 1 : Math.max(0.12, 0.5 - 0.1 * Math.abs(index - v.row))
                scale: now ? 1 : 0.92; transformOrigin: Item.Left
                Behavior on scale { NumberAnimation { duration: 380 * Load.k; easing.type: Load.back } } Behavior on opacity { NumberAnimation { duration: 380 * Load.k } } Behavior on color { ColorAnimation { duration: 380 * Load.k } }
            }
        }
        Empty { anchors.centerIn: parent; width: 320 }
    }
    Item {
        visible: v.look === "now"; anchors.fill: parent
        Verse { visible: v.found; x: 22; y: 14; width: 416; height: 60; size: 25; middle: true; ink: v.kit?.synced ? v.accent : Theme.text; text: v.look === "now" ? v.line(v.row) || "♪" : "" }
        Verse { visible: v.found; x: 22; y: 80; width: 416; height: 24; size: 14; rows: 1; middle: true; opacity: 0.55; text: v.look === "now" ? v.line(v.row + 1) : "" }
        Empty { anchors.centerIn: parent; width: 400; spacing: 4 }
    }
    Item {
        visible: v.look === "cover"; anchors.fill: parent
        ClippingRectangle {
            x: 14; y: 14; width: 142; height: 142; radius: 24; color: Theme.fade(0.12)
            Icon { anchors.centerIn: parent; width: 46; height: 46; name: "note"; opacity: 0.6 }
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 800; mipmap: true; source: v.p?.trackArtUrl ?? "" }
        }
        T { x: 174; y: 18; width: 248; maximumLineCount: 1; text: Song.title(v.p) || L.t("Музика"); opacity: 0.6; font.pixelSize: 12 }
        Verse { visible: v.found; x: 174; y: 38; width: 248; height: 82; size: 22; rows: 3; ink: v.kit?.synced ? v.accent : Theme.text; text: v.look === "cover" ? v.line(v.row) || "♪" : "" }
        Verse { visible: v.found; x: 174; y: 126; width: 248; height: 26; size: 13; rows: 1; opacity: 0.55; text: v.look === "cover" ? v.line(v.row + 1) : "" }
        T { visible: !v.found; x: 174; y: 38; width: 248; height: 114; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; text: v.status; font { pixelSize: 17; bold: true } }
    }
}
