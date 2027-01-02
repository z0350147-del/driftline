import QtQuick

// червона кнопка живлення: відкриває сон, перезапуск і вимкнення, кожне треба втримати
FocusScope {
    id: p
    property bool open: false
    property var acts: []           // { id, label, path, tint }
    property string hint
    property string face
    property color paper
    property color ink
    signal act(string id)
    signal closed()
    width: 64; height: 64
    function shut() { if (open) { open = false; closed() } }

    Text { id: say; anchors.horizontalCenter: parent.horizontalCenter; y: -164; text: p.hint; color: p.ink; opacity: p.open ? 0.85 : 0; font { family: p.face; pixelSize: 14 }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        SequentialAnimation { id: nudge; NumberAnimation { target: say; property: "scale"; to: 1.16; duration: 130; easing.type: Easing.OutCubic } NumberAnimation { target: say; property: "scale"; to: 1; duration: 320; easing.type: Easing.OutBack } } }
    Repeater {
        id: fan
        model: p.acts
        Hold {
            id: one
            required property int index
            required property var modelData
            property real q: p.open ? 1 : 0
            Behavior on q { SequentialAnimation { PauseAnimation { duration: p.open ? one.index * 45 : 0 } NumberAnimation { duration: p.open ? 420 : 200; easing.type: p.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.2 } } }
            x: 32 - width / 2 + (index - (p.acts.length - 1) / 2) * 124 * q; y: -4 - 120 * q
            opacity: Math.min(1, q); scale: 0.4 + 0.6 * q; visible: q > 0.01; enabled: p.open
            path: modelData.path; label: modelData.label; tint: modelData.tint; face: p.face; paper: p.paper; ink: p.ink
            onTapped: nudge.restart()
            onDone: if (p.open) { p.act(modelData.id) }
            KeyNavigation.right: fan.itemAt((index + 1) % p.acts.length)
            KeyNavigation.left: fan.itemAt((index + p.acts.length - 1) % p.acts.length)
            Keys.onEscapePressed: p.shut()
            Keys.onDownPressed: main.forceActiveFocus()
        }
    }
    Rectangle {
        id: main
        focus: true; activeFocusOnTab: true
        anchors.centerIn: parent; width: mm.pressed ? 58 : mm.containsMouse || activeFocus ? 68 : 64; height: width; radius: width / 2
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        color: p.open ? p.paper : "#ff4555"; Behavior on color { ColorAnimation { duration: 240 } }
        border { width: main.activeFocus ? 3 : 0; color: p.open ? "#ff4555" : "#ffffff" }
        Glyph { anchors.centerIn: parent; width: 28; height: 28; path: "M12 3 V12 M7 6.3 A8 8 0 1 0 17 6.3"; tint: "#ffffff"; opacity: p.open ? 0 : 1; rotation: p.open ? 90 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on rotation { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } } }
        Glyph { anchors.centerIn: parent; width: 26; height: 26; path: "M6 6 L18 18 M18 6 L6 18"; tint: p.ink; opacity: p.open ? 1 : 0; rotation: p.open ? 0 : -90; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on rotation { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } } }
        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (p.open) p.shut(); else p.open = true }
        function keyed() { if (p.open) p.shut(); else { p.open = true; fan.itemAt(0)?.forceActiveFocus() } }
        Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (!e.isAutoRepeat) keyed(); e.accepted = true } }
        Keys.onUpPressed: if (p.open) fan.itemAt(0)?.forceActiveFocus()
        Keys.onEscapePressed: p.shut()
    }
}
