import QtQuick
import qs.qml.core

// вміст вікна налаштувань. Окремо, щоб не висів у памʼяті, поки вікно закрите
Item {
    id: stage
    property var win
    property alias view: view
    property alias old: old
    // вікно виростає з острова
    SettingsView {
        id: view
        focus: true
        visible: win.open || opacity > 0     // закрите вікно нічого не анімує
        Keys.onEscapePressed: win.open = false
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.up ? (parent.height - height) / 2 : 6
        scale: win.up ? 1 : 0.2
        transformOrigin: Item.Top
        opacity: win.up ? 1 : 0
        Behavior on y { NumberAnimation { duration: win.cfg.animationMs; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: win.cfg.animationMs; easing.type: Easing.OutBack; easing.overshoot: win.cfg.overshoot * 0.5 } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        cfg: win.cfg; desk: Qt.size(parent.width, parent.height)
        themes: win.themes
        onPicked: t => win.blend(() => win.picked(t))
        onChanged: (k, v) => win.changed(k, v)
        onCloseRequested: win.open = false
    }
    ShaderEffectSource {
        id: old
        property alias melt: melt
        x: view.x; y: view.y; width: view.width; height: view.height; scale: view.scale; transformOrigin: Item.Top
        sourceItem: view; live: false; opacity: 0; visible: opacity > 0 && view.visible
        onScheduledUpdateCompleted: win.land()
        SequentialAnimation { id: melt; PauseAnimation { duration: 50 } NumberAnimation { target: old; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic } }
    }
}
