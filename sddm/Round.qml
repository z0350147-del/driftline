import QtQuick

// кругла чорна кнопка, що розкривається словом
Rectangle {
    id: b
    property string path
    property string label
    property string face
    property color accent
    property color paper
    property color ink
    property color over
    property bool wide: false
    signal clicked()
    activeFocusOnTab: true
    readonly property bool lit: m.containsMouse || activeFocus
    height: 48; radius: 24; width: lit || wide ? 48 + word.implicitWidth + 12 : 48; clip: true
    Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    color: paper
    Rectangle { anchors.fill: parent; radius: parent.radius; color: b.accent; opacity: b.lit ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
    readonly property color mark: lit ? over : ink
    scale: m.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
    Glyph { x: 14; y: 14; path: b.path; tint: b.mark }
    Text { id: word; x: 44; anchors.verticalCenter: parent.verticalCenter; text: b.label; textFormat: Text.PlainText; color: b.mark; opacity: b.lit || b.wide ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } font { family: b.face; pixelSize: 14; bold: true } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    Keys.onReturnPressed: b.clicked()
    Keys.onEnterPressed: b.clicked()
    Keys.onSpacePressed: b.clicked()
}
