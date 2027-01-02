import Quickshell
import QtQuick
import qs.qml.core

// вкладка VPN у меню мережі
Item {
    id: pane
    property var cfg
    property var vpn
    property bool shown: false
    property string sure: ""            // яке підключення просять прибрати
    onShownChanged: { sure = ""; if (shown) { vpn.refresh(); vpn.look() } }

    component Tap: Rectangle {
        id: tap
        property string icon
        property string tip
        property bool hot: false
        signal clicked()
        width: tip ? cap.implicitWidth + 28 : 34; height: 34; radius: 17
        color: hot ? "#ff6b61" : Theme.fade(tm.containsMouse ? 0.18 : 0.09)
        scale: tm.pressed ? 0.92 : 1
        Behavior on color { ColorAnimation { duration: 160 * Load.k } }
        Behavior on scale { NumberAnimation { duration: 200 * Load.k; easing.type: Load.back } }
        T { id: cap; anchors.centerIn: parent; visible: tap.tip !== ""; text: tap.tip; color: tap.hot ? "#ffffff" : Theme.text }
        Icon { anchors.centerIn: parent; visible: !tap.tip; width: 16; height: 16; name: tap.icon }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { Sfx.pick(); tap.clicked() } }
    }

    Column {
        anchors.centerIn: parent; spacing: 10; width: 400
        visible: pane.vpn.list.length === 0 && pane.vpn.found.length === 0
        Icon { anchors.horizontalCenter: parent.horizontalCenter; width: 44; height: 44; name: "shield"; opacity: 0.4 }
        T { width: 400; horizontalAlignment: Text.AlignHCenter; text: L.t("Поклади файл .conf або .ovpn від свого VPN у Завантаження, і він з’явиться тут"); wrapMode: Text.Wrap; maximumLineCount: 3; opacity: 0.65 }
        Tap { anchors.horizontalCenter: parent.horizontalCenter; tip: L.t("Перевірити"); onClicked: pane.vpn.look() }
    }
    Flickable {
        width: 558; height: parent.height - (pane.vpn.error ? 50 : 0); contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            width: 558; spacing: 8
            Repeater {
                model: pane.vpn.list
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool on: modelData.on
                    readonly property bool busy: pane.vpn.busy === modelData.id
                    width: 558; height: 62; radius: 20; color: Theme.fade(rm.containsMouse ? 0.13 : 0.06)
                    border { width: on ? 1.5 : 0; color: pane.cfg.color1 }
                    Behavior on color { ColorAnimation { duration: 180 * Load.k } }
                    MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; enabled: !pane.vpn.busy; onClicked: { Sfx.play(row.on ? "off" : "on"); pane.vpn.toggle(row.modelData) } }
                    Icon { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; name: "shield"; tint: row.on ? pane.cfg.color1 : Theme.text
                        SequentialAnimation on opacity { running: row.busy && pane.shown; loops: Animation.Infinite; alwaysRunToEnd: true; NumberAnimation { to: 0.3; duration: 420 } NumberAnimation { to: 1; duration: 420 } } }
                    T { x: 62; y: 12; width: 330; text: row.modelData.name; font { pixelSize: 14; bold: true } }
                    T { x: 62; y: 34; text: row.busy ? L.t("Зачекай…") : row.on ? L.t("Під’єднано") : row.modelData.kind; font.pixelSize: 11; opacity: 0.55 }
                    Row {
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } spacing: 12
                        Tap { visible: !row.on && (rm.containsMouse || dh.hovered || hot); hot: pane.sure === row.modelData.id; icon: "trash"; tip: hot ? L.t("Точно прибрати?") : ""
                            HoverHandler { id: dh }
                            onClicked: if (hot) { pane.sure = ""; pane.vpn.drop(row.modelData) } else pane.sure = row.modelData.id }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter; width: 54; height: 32; radius: 16; color: row.on ? pane.cfg.color1 : Theme.fade(0.16)
                            Behavior on color { ColorAnimation { duration: 220 * Load.k } }
                            Rectangle { y: 4; x: row.on ? 26 : 4; width: 24; height: 24; radius: 12; color: row.on ? Theme.bg : Theme.text; Behavior on x { NumberAnimation { duration: 280 * Load.k; easing.type: Load.back } } }
                        }
                    }
                }
            }
            T { visible: pane.vpn.found.length > 0; x: 4; topPadding: 6; text: L.t("Знайдено в Завантаженнях"); opacity: 0.55; font { pixelSize: 13; bold: true } }
            Repeater {
                model: pane.vpn.found
                Rectangle {
                    id: file
                    required property string modelData
                    width: 558; height: 52; radius: 18; color: Theme.fade(0.05)
                    Icon { x: 20; anchors.verticalCenter: parent.verticalCenter; name: "file" }
                    T { x: 62; width: 340; anchors.verticalCenter: parent.verticalCenter; text: file.modelData.split("/").pop() }
                    Tap { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } tip: pane.vpn.busy === file.modelData ? L.t("Зачекай…") : L.t("Додати"); onClicked: pane.vpn.add(file.modelData) }
                }
            }
        }
    }
    Rectangle {
        visible: pane.vpn.error !== ""; y: parent.height - height; width: 558; height: 42; radius: 21; color: Qt.alpha("#ff6b61", 0.18)
        T { anchors.centerIn: parent; text: pane.vpn.error }
    }
}
