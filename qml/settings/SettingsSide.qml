import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// меню налаштувань: профіль, пошук і сторінки за групами
Rectangle {
    id: side
    property var cfg
    property int page: 0
    property var counts: ({})       // під час пошуку: скільки знайдено на сторінці
    readonly property bool finding: field.text.trim() !== ""
    property alias text: field.text
    signal go(int page)
    signal closed()
    function type(t) { field.forceActiveFocus(); field.text += t; Sfx.key(false) }
    width: 220; color: Theme.fade(0.04)

    readonly property int rowH: 24
    function rowY(p) {
        let y = 0
        for (const g of SettingsKit.groups) { y += 20; for (const q of g[1]) { if (q === p) return y; y += rowH } y += 4 }
        return 0
    }
    readonly property real tall: SettingsKit.groups.reduce((n, g) => n + 24 + g[1].length * rowH, 0)

    Rectangle {
        x: 12; y: 12; width: 196; height: 46; radius: 16
        readonly property bool sel: side.page === 14 && !side.finding
        color: sel ? side.cfg.color1 : prof.containsMouse ? Theme.fade(0.14) : Theme.fade(0.07)
        Behavior on color { ColorAnimation { duration: 200 } }
        scale: prof.pressed ? 0.97 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        ClippingRectangle {
            x: 6; y: 6; width: 34; height: 34; radius: 17; color: Theme.fade(0.2)
            T { anchors.centerIn: parent; text: name.text.charAt(0).toUpperCase(); font { pixelSize: 17; bold: true } color: name.color }
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 160; source: Thumbs.url(side.cfg.avatar) }
        }
        T { id: name; x: 49; y: 6; width: 102; text: side.cfg.nick || Quickshell.env("USER"); font { pixelSize: 14; bold: true } color: parent.sel ? Theme.bg : Theme.text }
        T { x: 49; y: 25; width: 102; text: side.cfg.tag || L.t("Профіль"); font.pixelSize: 11; color: name.color; opacity: 0.65 }
        Logo { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30; c1: side.cfg.color1 }
        MouseArea { id: prof; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); side.go(14) } }
    }
    Rectangle {
        x: 12; y: 66; width: 196; height: 34; radius: 17
        color: Theme.fade(field.activeFocus ? 0.12 : 0.06)
        border { width: field.activeFocus ? 2 : 0; color: side.cfg.color1 }
        Behavior on color { ColorAnimation { duration: 150 } }
        Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "search"; opacity: 0.6 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
        TextInput {
            KeySound {}
            id: field
            x: 38; width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter
            color: Theme.text; font.pixelSize: 13; clip: true; selectByMouse: true
            Keys.onEscapePressed: { if (text) text = ""; else side.closed() }
            T { visible: !field.text; text: L.t("Знайти налаштування"); opacity: 0.45 }
        }
        T { visible: field.text !== ""; x: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; text: "✕"; opacity: 0.6; MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: field.text = "" } }
    }
    // довідка завжди під рукою
    Rectangle {
        id: help
        readonly property bool sel: side.page === 16 && !side.finding
        x: 12; y: parent.height - 46; width: 196; height: 34; radius: 17
        color: sel ? side.cfg.color1 : hm.containsMouse ? Theme.fade(0.14) : "transparent"
        border { width: sel ? 0 : 1.5; color: Qt.alpha(side.cfg.color1, 0.7) }
        Behavior on color { ColorAnimation { duration: 200 } }
        scale: hm.pressed ? 0.96 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: "help"; tint: help.sel ? Theme.bg : side.cfg.color1; rotation: hm.containsMouse ? 12 : 0; Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } }
        T { x: 44; anchors.verticalCenter: parent.verticalCenter; text: L.t("Як користуватись"); font { pixelSize: 13; bold: true } color: help.sel ? Theme.bg : Theme.text }
        MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); side.go(16) } }
    }
    Flickable {
        x: 0; y: 106; width: parent.width; height: parent.height - 158; contentHeight: side.tall; clip: true; boundsBehavior: Flickable.StopAtBounds
        // верх і низ плашки рухаються з різною швидкістю, тому вона «дрейфує»
        Rectangle {
            property real head: side.rowY(side.page)
            property real tail: side.rowY(side.page) + side.rowH
            Behavior on head { NumberAnimation { duration: side.cfg.animationMs * 0.4; easing.type: Easing.OutCubic } }
            Behavior on tail { NumberAnimation { duration: side.cfg.animationMs * 0.65; easing.type: Easing.InOutCubic } }
            x: 12; width: 196; radius: 12; color: side.cfg.color1
            y: Math.min(head, tail - side.rowH); height: Math.max(side.rowH, Math.abs(tail - head))
            opacity: side.finding || side.page === 14 || side.page === 16 ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 180 } }
        }
        Repeater {
            model: SettingsKit.groups
            T { required property var modelData; x: 24; y: side.rowY(modelData[1][0]) - 18; text: modelData[0]; font.pixelSize: 11; opacity: 0.45 }
        }
        Repeater {
            model: SettingsKit.order.slice(1, -1)
            Rectangle {
                id: tab
                required property int modelData
                readonly property bool sel: side.page === modelData && !side.finding
                readonly property int hits: side.counts[modelData] ?? 0
                readonly property color ink: sel ? Theme.bg : Theme.text
                x: 12; y: side.rowY(modelData); width: 196; height: side.rowH; radius: 12
                color: !sel && tm.containsMouse ? Theme.fade(0.08) : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }
                opacity: side.finding && !hits ? 0.3 : 1; Behavior on opacity { NumberAnimation { duration: 180 } }
                Icon { x: 12 + (tm.containsMouse && !tab.sel ? 3 : 0); Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutBack } } anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: SettingsKit.pages[tab.modelData][0]; tint: tab.ink; opacity: tab.sel ? 1 : 0.7 }
                T { x: 38; width: 150; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; anchors.verticalCenter: parent.verticalCenter; text: SettingsKit.pages[tab.modelData][1]; font { pixelSize: 13; bold: tab.sel } color: tab.ink; opacity: tab.sel ? 1 : 0.75 }
                Rectangle {
                    visible: side.finding && tab.hits > 0; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 18; radius: 9; color: side.cfg.color1
                    T { anchors.centerIn: parent; text: tab.hits; color: Theme.bg; font { pixelSize: 11; bold: true } }
                }
                // вийшла нова версія
                Rectangle {
                    visible: tab.modelData === 17 && Updates.fresh && !side.finding
                    anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    width: nt.implicitWidth + 16; height: 20; radius: 10; color: tab.sel ? Theme.bg : side.cfg.color1
                    T { id: nt; anchors.centerIn: parent; text: Updates.latest; color: tab.sel ? Theme.text : Theme.bg; font { pixelSize: 11; bold: true } }
                    SequentialAnimation on scale { running: side.visible && Updates.fresh; loops: Animation.Infinite; NumberAnimation { to: 1.12; duration: 260; easing.type: Easing.OutQuad } NumberAnimation { to: 1; duration: 420; easing.type: Easing.OutBack } PauseAnimation { duration: 1800 } }
                }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); side.go(tab.modelData) } }
            }
        }
    }
}
