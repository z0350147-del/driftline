import QtQuick
import qs.qml.core

Rectangle {
    id: card
    property var cfg
    property var flow
    readonly property bool asking: !!flow?.isResponseRequired
    width: 420; height: col.height + 48; radius: 32
    color: "#" + String(cfg.background).slice(-6)
    border { width: 1; color: Theme.fade(0.14) }
    transform: [Appear { from: 40 }, Translate { id: shake }]
    function send() { if (!asking) return; flow.submit(input.text); input.text = "" }
    function cancel() { input.text = ""; flow?.cancelAuthenticationRequest() }
    onAskingChanged: if (asking) input.forceActiveFocus()
    Component.onCompleted: input.forceActiveFocus()
    Connections { target: card.flow; ignoreUnknownSignals: true; function onAuthenticationFailed() { input.text = ""; no.restart() } }
    SequentialAnimation {
        id: no
        loops: 2
        NumberAnimation { target: shake; property: "x"; to: -14; duration: 60 }
        NumberAnimation { target: shake; property: "x"; to: 14; duration: 90 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 60 }
    }
    Column {
        id: col
        x: 24; y: 24; width: parent.width - 48; spacing: 12
        Logo { anchors.horizontalCenter: parent.horizontalCenter; width: 72; height: 72; c1: card.cfg.color1 }
        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: L.t("Потрібен пароль"); font { pixelSize: 20; bold: true } }
        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 4; text: card.flow?.message ?? ""; opacity: 0.75 }
        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: card.flow?.actionId ?? ""; font.pixelSize: 11; opacity: 0.4 }
        Rectangle {
            width: parent.width; height: 48; radius: 16; color: Theme.fade(0.08)
            border { width: 2; color: card.flow?.failed ? "#ff6b61" : input.activeFocus ? card.cfg.color1 : "transparent" }
            TextInput {
                font.family: Theme.face
                KeySound {}
                id: input
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; focus: true
                color: Theme.text; font.pixelSize: 17; selectByMouse: false
                echoMode: card.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                enabled: card.asking
                onAccepted: card.send()
                Keys.onEscapePressed: card.cancel()
                T { visible: !input.text; anchors.verticalCenter: parent.verticalCenter; text: card.asking ? L.t("Пароль") : L.t("Перевіряю…"); opacity: 0.45; font.pixelSize: 15 }
            }
        }
        T {
            width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: text !== ""; font.pixelSize: 12
            text: card.flow?.supplementaryMessage || (card.flow?.failed ? L.t("Пароль не підійшов, спробуй ще раз") : "")
            color: card.flow?.failed || card.flow?.supplementaryIsError ? "#ff6b61" : Theme.text
        }
        Row {
            spacing: 10
            Repeater {
                model: [L.t("Скасувати"), L.t("Підтвердити")]
                Rectangle {
                    id: b
                    required property string modelData
                    required property int index
                    width: (col.width - 10) / 2; height: 44; radius: 22
                    color: index ? card.cfg.color1 : Theme.fade(bm.containsMouse ? 0.18 : 0.1)
                    opacity: index && !card.asking ? 0.5 : 1
                    scale: bm.pressed ? 0.94 : 1
                    Behavior on scale { NumberAnimation { duration: 180 * Load.k; easing.type: Load.back } }
                    T { anchors.centerIn: parent; text: b.modelData; font.bold: true; color: b.index ? Theme.bg : Theme.text }
                    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: b.index ? card.send() : card.cancel() }
                }
            }
        }
    }
}
