import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs.qml.core
import qs.qml.widgets

// фото в нотатці: стовпчик праворуч від тексту, перегляд на всю вкладку й вибір із тек
Item {
    id: p
    property var cfg
    property var pics: []             // назви файлів у теці dir
    readonly property string dir: Quickshell.statePath("notes")
    property bool picking: false
    property int shown: -1            // яке фото відкрите
    property string bad: ""
    readonly property bool busy: picking || shown >= 0
    signal added(var names)
    signal removed(string name)
    width: 598; height: 300
    onPicsChanged: if (shown >= pics.length) shown = pics.length - 1
    onShownChanged: if (shown >= 0) full.forceActiveFocus()
    onPickingChanged: if (picking) pick.forceActiveFocus()
    onBusyChanged: if (!busy) done()
    signal done
    function put(files) { if (!files.length || work.running) return; bad = ""; work.command = ["python3", "-I", Quickshell.shellPath("scripts/notepic.py"), dir].concat(files); work.running = true }
    function paste() { put(["--paste"]) }
    function close() { picking = false; shown = -1 }
    Process { id: work; stdout: StdioCollector { onStreamFinished: {
        let r = { names: [], error: "kind" }; try { r = JSON.parse(text) } catch (e) {}
        if (r.names.length) p.added(r.names)
        p.bad = ({ kind: L.t("Це не схоже на фото"), big: L.t("Фото завелике: до 40 МБ"), empty: L.t("У буфері немає фото") })[r.error] ?? ""
    } } }

    ListView {
        id: strip
        visible: p.pics.length > 0
        x: 470; y: 14; width: 114; height: 228; spacing: 8; clip: true; boundsBehavior: Flickable.StopAtBounds
        model: p.pics
        delegate: ClippingRectangle {
            id: th
            required property string modelData
            required property int index
            width: 114; height: p.pics.length > 1 ? 110 : 148; radius: 16; color: Theme.fade(0.08)
            Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(342, 444); mipmap: true; source: "file://" + p.dir + "/" + th.modelData; scale: tm.containsMouse ? 1.07 : 1; Behavior on scale { NumberAnimation { duration: 260 * Load.k; easing.type: Easing.OutCubic } } }
            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.pick(); p.shown = th.index } }
            Rectangle {
                anchors { right: parent.right; top: parent.top; margins: 5 } width: 20; height: 20; radius: 10; color: xm.containsMouse ? "#ff453a" : "#b3000000"
                opacity: tm.containsMouse || xm.containsMouse ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } }
                Icon { anchors.centerIn: parent; width: 11; height: 11; name: "x"; tint: "#ffffff" }
                MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); p.removed(th.modelData) } }
            }
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: w => strip.contentY = Math.max(0, Math.min(Math.max(0, strip.contentHeight - strip.height), strip.contentY - w.angleDelta.y)) }
    }

    // ── вибір ──
    Rectangle {
        id: pick; Keys.onEscapePressed: p.picking = false
        anchors.fill: parent; radius: 24; color: "#141416"; opacity: p.picking ? 1 : 0; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: w => w.accepted = true }
        PhotoPick { x: 16; y: 14; width: parent.width - 32; height: parent.height - 22; cfg: p.cfg; open: p.picking; onPicked: path => { p.put([path]); p.picking = false } }
        Btn { anchors { right: parent.right; rightMargin: 14 } y: 14; cfg: p.cfg; on: true; icon: "x"; onClicked: p.picking = false }
    }

    // ── перегляд: на всю вкладку, разом зі списком ──
    Rectangle {
        id: full
        x: -282; width: 880; height: 300; radius: 24; color: "#0c0c0e"; opacity: p.shown >= 0 ? 1 : 0; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 180 * Load.k } }
        readonly property string name: p.pics[p.shown] ?? ""
        function step(d) { p.shown = (p.shown + d + p.pics.length) % p.pics.length }
        Keys.onEscapePressed: p.shown = -1
        Keys.onLeftPressed: step(-1)
        Keys.onRightPressed: step(1)
        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: p.shown = -1; onWheel: w => full.step(w.angleDelta.y > 0 ? -1 : 1) }
        Image { anchors.fill: parent; anchors.margins: 10; asynchronous: true; fillMode: Image.PreserveAspectFit; autoTransform: true; sourceSize: Qt.size(2560, 1200); mipmap: true; source: full.name ? "file://" + p.dir + "/" + full.name : "" }
        EditKnob { visible: p.pics.length > 1; x: 14; anchors.verticalCenter: parent.verticalCenter; cfg: p.cfg; icon: "prev"; onClicked: full.step(-1) }
        EditKnob { visible: p.pics.length > 1; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } cfg: p.cfg; icon: "next"; onClicked: full.step(1) }
        Row {
            anchors { right: parent.right; rightMargin: 14 } y: 14; spacing: 8
            EditKnob { cfg: p.cfg; icon: "full"; onClicked: Screens.run(["xdg-open", p.dir + "/" + full.name]) }
            EditKnob { cfg: p.cfg; icon: "trash"; onClicked: { const n = full.name; if (p.pics.length === 1) p.shown = -1; p.removed(n) } }
            EditKnob { cfg: p.cfg; icon: "x"; onClicked: p.shown = -1 }
        }
    }
}
