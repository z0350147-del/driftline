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
    function mins(i) { return i ? Number(i.slice(11, 13)) * 60 + Number(i.slice(14, 16)) : 0 }
    readonly property string rise: h.wx?.daily.sunrise[0] ?? ""
    readonly property string fall: h.wx?.daily.sunset[0] ?? ""
    readonly property real k: rise ? Math.max(0, Math.min(1, (s.now.getHours() * 60 + s.now.getMinutes() - mins(rise)) / Math.max(1, mins(fall) - mins(rise)))) : 0
    readonly property bool up: k > 0 && k < 1
    property real shown: 0
    Component.onCompleted: shown = Qt.binding(() => k)
    Behavior on shown { NumberAnimation { duration: 1600 * Load.k; easing.type: Easing.InOutCubic } }
    readonly property string rest: {
        if (!rise) return L.t("Чекаю на погоду")
        const n = s.now.getHours() * 60 + s.now.getMinutes(), m = n < mins(rise) ? mins(rise) - n : n < mins(fall) ? mins(fall) - n : 0
        const t = (m >= 60 ? Math.floor(m / 60) + L.t(" год ") : "") + m % 60 + L.t(" хв")
        return n < mins(rise) ? L.t("Схід через ") + t : n < mins(fall) ? L.t("Світла ще ") + t : L.t("Сонце вже сіло")
    }
    Item {
        visible: v.look === "arc"; anchors.fill: parent
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { fillColor: "transparent"; strokeWidth: 3; strokeColor: Theme.fade(0.16); strokeStyle: ShapePath.DashLine; dashPattern: [2, 3]; PathAngleArc { centerX: 150; centerY: 122; radiusX: 114; radiusY: 92; startAngle: 180; sweepAngle: 180 } }
            ShapePath { fillColor: "transparent"; strokeWidth: 4; strokeColor: v.shown > 0.01 ? v.accent : "transparent"; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 150; centerY: 122; radiusX: 114; radiusY: 92; startAngle: 180; sweepAngle: 180 * v.shown } } }
        SkyIcon { width: 34; height: 34; x: 150 - 114 * Math.cos(Math.PI * v.shown) - 17; y: 122 - 92 * Math.sin(Math.PI * v.shown) - 17; sky: L.t("Ясно"); night: !v.up; tint: v.accent; running: v.live && v.visible }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 92; text: v.rest; font.bold: true }
        T { x: 20; y: 148; text: v.rise.slice(11); opacity: 0.65 } T { anchors.right: parent.right; anchors.rightMargin: 20; y: 148; text: v.fall.slice(11); opacity: 0.65 }
    }
    Item {
        visible: v.look === "line"; anchors.fill: parent
        T { x: 22; y: 14; text: v.rest; font.bold: true }
        WgBar { id: sb; x: 22; y: 48; width: 256; height: 8; tint: v.accent; value: v.k; live: v.live }
        Rectangle { x: 22 + 238 * v.shown; y: 43; width: 18; height: 18; radius: 9; color: v.accent; border { width: 4; color: Theme.bg } }
        T { x: 22; y: 68; text: v.rise.slice(11); opacity: 0.65 } T { anchors.right: parent.right; anchors.rightMargin: 22; y: 68; text: v.fall.slice(11); opacity: 0.65 }
    }
    Row {
        visible: v.look === "pair"; anchors.centerIn: parent; spacing: 30
        Repeater { model: [[L.t("Схід"), v.rise, false], [L.t("Захід"), v.fall, true]]
            Column { id: sp; required property var modelData; spacing: 4
                SkyIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40; sky: L.t("Ясно"); night: sp.modelData[2]; tint: v.accent; running: v.live && v.visible }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: sp.modelData[1].slice(11) || "--"; font { pixelSize: 20; bold: true } }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: sp.modelData[0]; opacity: 0.6; font.pixelSize: 12 } } }
    }
}
