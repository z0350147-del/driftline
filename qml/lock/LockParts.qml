import QtQuick

// частини замка на екрані редактора: вибрати, перетягнути, збільшити
Item {
    id: e
    property var src            // об'єкт із lockLook, lockClock і lockWidgets
    property var cfg
    property var s
    property int scene: 0
    property bool edit: false
    property bool live: true
    property string sel: ""
    property bool moving: false
    property bool midX: false   // прилипло до середини
    signal commit(var look)
    readonly property var list: LockKit.parts.filter(p => p.scene === 2 || p.scene === scene).map(p => p.id)
    function at(id) { return scene === 1 ? LockKit.aside(src, id, width, height) : LockKit.at(src, id, width, height) }
    function patch(id, p) { commit(LockKit.patch(src.lockLook, id, p)) }
    function put(id, x, y) { patch(id, LockKit.part(id).tall ? { y: y / height } : { x: x / width, y: y / height }) }
    function resize(id, k) { patch(id, { k: Math.round(Math.max(0.5, Math.min(2, k)) * 20) / 20 }) }
    function nudge(dx, dy) { if (!sel) return; const a = at(sel); put(sel, a.x + dx, a.y + dy) }
    onSceneChanged: sel = ""

    Rectangle { visible: e.midX && e.moving; x: e.width / 2; width: 1; height: e.height; color: e.cfg.color1 }
    Repeater {
        model: LockKit.parts.map(p => p.id)
        Item {
            id: box
            required property string modelData
            readonly property var a: e.at(modelData)
            readonly property bool tall: LockKit.part(modelData).tall === true
            readonly property bool picked: e.edit && e.sel === modelData
            visible: e.list.indexOf(modelData) >= 0 && (!a.hide || picked)
            opacity: a.hide ? 0.3 : 1
            width: a.w * a.k; height: a.h * a.k; z: picked ? 3 : 0
            function place() { x = a.x - a.w * a.k / 2; y = a.y - a.h * a.k / 2 }   // не width: у цю мить він ще старий
            onAChanged: if (!area.drag.active) place()
            Component.onCompleted: { place(); ready = true }
            property bool ready: false
            Behavior on x { enabled: box.ready && box.visible && !area.drag.active; NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
            Behavior on y { enabled: box.ready && box.visible && !area.drag.active; NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
            Loader {
                anchors.centerIn: parent; width: box.a.w; height: box.a.h; scale: box.a.k; active: box.visible
                sourceComponent: LockSample { src: e.src; cfg: e.cfg; s: e.s; part: box.modelData; live: e.live }
            }
            Rectangle {
                anchors.fill: parent; anchors.margins: -6; visible: e.edit; color: "transparent"; radius: 20
                border { width: box.picked ? 3 : area.containsMouse ? 2 : 1; color: box.picked || area.containsMouse ? e.cfg.color1 : "#33ffffff" }
            }
            MouseArea {
                id: area
                anchors.fill: parent; enabled: e.edit; hoverEnabled: true; cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag { target: box; threshold: 4; axis: box.tall ? Drag.YAxis : Drag.XAndYAxis; minimumX: 0; maximumX: Math.max(0, e.width - box.width); minimumY: 0; maximumY: Math.max(0, e.height - box.height) }
                drag.onActiveChanged: e.moving = drag.active
                onPressed: e.sel = box.modelData
                onPositionChanged: {
                    if (!drag.active || box.tall) return
                    const mid = (e.width - box.width) / 2
                    e.midX = Math.abs(box.x - mid) < 12
                    if (e.midX) box.x = mid
                }
                onReleased: {
                    e.midX = false
                    const cx = box.x + box.width / 2, cy = box.y + box.height / 2
                    if (Math.abs(cx - box.a.x) > 0.5 || Math.abs(cy - box.a.y) > 0.5) e.put(box.modelData, cx, cy)
                }
                onWheel: w => { if (!box.tall) e.resize(box.modelData, box.a.my + (w.angleDelta.y > 0 ? 0.05 : -0.05)) }
            }
        }
    }
}
