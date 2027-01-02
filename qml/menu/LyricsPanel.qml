import QtQuick
import qs.qml.core

Item {
    id: ly
    property var cfg
    property var s
    readonly property var kit: s.lyrics
    readonly property var p: s.player
    readonly property bool synced: !!kit?.synced
    readonly property int current: synced ? kit.current : -1
    onVisibleChanged: kit?.use(ly, visible)
    Component.onCompleted: kit?.use(ly, visible)
    Component.onDestruction: kit?.use(ly, false)

    T { anchors.centerIn: parent; visible: text !== ""; text: ly.kit?.status ?? ""; opacity: 0.6 }

    ListView {
        id: view
        anchors.fill: parent; clip: true; spacing: 4
        model: ly.kit?.lines ?? []
        currentIndex: ly.current
        preferredHighlightBegin: height * 0.4
        preferredHighlightEnd: height * 0.4 + 36
        highlightRangeMode: ly.synced ? ListView.ApplyRange : ListView.NoHighlightRange
        highlightMoveDuration: ly.cfg.animationMs
        highlightMoveVelocity: -1
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            readonly property bool now: ly.current === index
            width: view.width; height: txt.implicitHeight + 10
            Text {
                id: txt
                x: 6; y: 5; width: (parent.width - 12) / 1.12
                text: line.modelData.text; textFormat: Text.PlainText; wrapMode: Text.Wrap
                transformOrigin: Item.Left
                font { pixelSize: 18; bold: true }
                color: line.now ? ly.cfg.color1 : Theme.text
                opacity: !ly.synced ? 0.85 : line.now ? 1 : 0.35
                scale: line.now ? 1.12 : 1
                Behavior on scale { NumberAnimation { duration: 300 * Load.k; easing.type: Load.back } }
                Behavior on opacity { NumberAnimation { duration: 300 * Load.k } }
                Behavior on color { ColorAnimation { duration: 300 * Load.k } }
            }
            MouseArea { anchors.fill: parent; enabled: ly.synced; onClicked: if (ly.p?.canSeek) ly.p.position = line.modelData.at }
        }
    }
}
