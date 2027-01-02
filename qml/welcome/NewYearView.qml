import Quickshell.Wayland
import QtQuick
import qs.qml.core

// відлік, удар, салют і вітання. Усе міряється від півночі: rest секунд лишилось, після неї від'ємне
Item {
    id: v
    property var screen
    property real rest: 10
    property int count: 10
    property int year: 2027
    property string name: ""
    property color accent: "#ffcf5c"
    readonly property bool come: rest <= 0
    // окремі перемикачі: умова просто в running щокадру запускала б анімацію наново, щойно та скінчиться
    readonly property bool rocket: rest <= 0.6
    readonly property bool tense: rest <= 0.5
    readonly property bool calm: rest < -10        // вітання пішло, салют грає над новим столом
    readonly property int step: come ? Math.floor(-rest / 0.5) : -1     // удари музики
    readonly property real unit: Math.min(width / 16, height / 9)
    property bool counts: false         // пропустили північ: без відліку, одразу салют
    property bool up: false
    onComeChanged: if (come) counts = false
    Component.onCompleted: { counts = rest > 2; up = true }

    Rectangle { anchors.fill: parent; color: "#03040c"; opacity: !v.up || v.calm ? 0 : v.come ? 0.86 : v.counts ? 0.60 - v.count * 0.022 : 0; Behavior on opacity { NumberAnimation { duration: v.calm ? 1400 : 420 } } }

    // ── відлік ──
    Item {
        anchors.fill: parent
        visible: v.counts && !v.come
        opacity: v.up ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250 * Load.k } }
        ShaderEffect {
            anchors.fill: parent
            property real t: 0
            property real beat: 1
            property real togo: Math.max(0, v.rest)
            property real crack: v.count === 3 ? 0.20 : v.count === 2 ? 0.52 : v.count <= 1 ? 1.25 : 0
            Behavior on crack { NumberAnimation { duration: 180 * Load.k; easing.type: Easing.OutExpo } }
            property size res: Qt.size(width, height)
            property color accent: v.accent
            fragmentShader: "../../shaders/pulse.frag.qsb"
            NumberAnimation on t { from: 0; to: 12; duration: 12000 }
            NumberAnimation on beat { id: hit; from: 0; to: 1; duration: 980 }
        }
        component Num: Text {
            anchors.centerIn: parent
            text: Math.max(1, v.count); color: "#ffffff"
            font { family: Theme.display; weight: Font.Black; pixelSize: v.unit * 4.4 }
        }
        Num { id: ghost; color: v.accent }
        Num { id: red; color: "#ff2e5e"; anchors.horizontalCenterOffset: -split.x }
        Num { id: blue; color: "#23d5ff"; anchors.horizontalCenterOffset: split.x }
        Num { id: num; onTextChanged: { slam.restart(); hit.restart() } }
        QtObject { id: split; property real x: 0 }
        ParallelAnimation {
            id: slam
            running: true
            NumberAnimation { target: num; property: "scale"; from: 1.55; to: 1; duration: 420; easing.type: Easing.OutExpo }
            NumberAnimation { target: num; property: "rotation"; from: v.count % 2 ? 7 : -7; to: 0; duration: 620; easing.type: Load.back }
            NumberAnimation { target: split; property: "x"; from: v.unit * 0.42; to: 0; duration: 520; easing.type: Easing.OutExpo }
            NumberAnimation { targets: [red, blue]; property: "opacity"; from: 0.85; to: 0; duration: 520 }
            NumberAnimation { target: ghost; property: "scale"; from: 1; to: 2.7; duration: 820; easing.type: Easing.OutCubic }
            NumberAnimation { target: ghost; property: "opacity"; from: 0.42; to: 0; duration: 820; easing.type: Easing.OutQuad }
        }
    }

    // ── салют ──
    ShaderEffect {
        id: salute
        anchors.fill: parent
        visible: t > -0.6
        property real t: -0.6
        property real last: 13.5
        property size res: Qt.size(width, height)
        property color accent: v.accent
        fragmentShader: "../../shaders/salute.frag.qsb"
        NumberAnimation on t { running: v.rocket; from: -0.6; to: 17.4; duration: 18000 }
    }

    // ── вітання ──
    Item {
        id: words
        anchors.fill: parent
        opacity: v.calm ? 0 : 1
        transform: Translate { y: v.calm ? -v.unit * 0.8 : 0; Behavior on y { NumberAnimation { duration: 900 * Load.k; easing.type: Easing.InCubic } } }
        Behavior on opacity { NumberAnimation { duration: 800 * Load.k } }
        property real kick: 0
        scale: 1 + 0.045 * kick
        NumberAnimation { id: bump; target: words; property: "kick"; from: 1; to: 0; duration: 380; easing.type: Easing.OutCubic }
        Connections { target: v; function onStepChanged() { if (v.step > 1) bump.restart() } }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -v.unit * 0.45 }
            Repeater {
                model: String(v.year).split("")
                NewYearDigit {
                    id: digit
                    required property string modelData
                    required property int index
                    text: modelData; size: v.unit * 3.3; t: salute.t; opacity: 0.004      // ледь є: літери готуються ще під час відліку, а не в мить удару
                    SequentialAnimation {
                        running: v.come
                        PauseAnimation { duration: 80 + digit.index * 100 }
                        ParallelAnimation {
                            NumberAnimation { target: digit; property: "opacity"; to: 1; duration: 90 }
                            NumberAnimation { target: digit; property: "scale"; from: 3.2; to: 1; duration: 460; easing.type: Easing.OutExpo }
                            NumberAnimation { target: digit; property: "rotation"; from: digit.index % 2 ? 26 : -26; to: 0; duration: 620; easing.type: Load.back }
                        }
                    }
                }
            }
        }
        Row {
            id: wish
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: v.unit * 1.75 }
            scale: Math.min(1, v.width * 0.88 / Math.max(1, width))
            Repeater {
                model: Array.from(L.t("З Новим роком") + (v.name ? ", " + v.name : "") + "!")
                Text {
                    id: letter
                    required property string modelData
                    required property int index
                    text: modelData; textFormat: Text.PlainText; color: "#ffcf5c"; opacity: 0.004
                    font { family: Theme.display; weight: Font.Bold; pixelSize: v.unit * 0.72 }
                    transform: Translate { id: lift; y: v.unit * 0.9 }
                    SequentialAnimation {
                        running: v.come
                        PauseAnimation { duration: 800 + letter.index * 32 }
                        ParallelAnimation {
                            NumberAnimation { target: letter; property: "opacity"; to: 1; duration: 220 }
                            NumberAnimation { target: lift; property: "y"; to: 0; duration: 640; easing.type: Load.back; easing.overshoot: 2.2 }
                        }
                    }
                }
            }
        }
    }

    // ── старий екран: знімок в останню мить, що розлітається на 224 скалки ──
    // час скалок живе тут, а не в них: інакше, коли їх прибирають, вони на мить стають на місце
    property real blast: -0.5
    NumberAnimation on blast { running: v.tense; from: -0.5; to: 2.4; duration: 2900 }      // спершу скло дрижить, далі розлітається
    Loader {
        id: old
        anchors.fill: parent
        active: v.rest < 5 && v.rest > -2.6
        sourceComponent: Item {
            // стоїть за краєм вікна: коли скалки зникають, сам знімок не має блимнути
            ScreencopyView { id: shot; x: v.width * 2; width: v.width; height: v.height; captureSource: null; live: false }
            ShaderEffectSource { id: tex; anchors.fill: parent; sourceItem: shot; hideSource: true; visible: false }
            Connections { target: v; function onRestChanged() { if (v.rest <= 0.62 && v.rest > 0 && !shot.captureSource) shot.captureSource = v.screen } }
            Repeater {
                model: 224
                ShaderEffect {
                    required property int index
                    readonly property int box: index >> 1
                    anchors.fill: parent
                    visible: shot.hasContent && v.blast < 2.35
                    blending: true
                    property variant src: tex
                    property real t: v.blast
                    property real part: index % 2
                    property point cell: Qt.point(box % 14, Math.floor(box / 14))
                    property size res: Qt.size(width, height)
                    vertexShader: "../../shaders/shard.vert.qsb"
                    fragmentShader: "../../shaders/shard.frag.qsb"
                }
            }
        }
    }
    Rectangle { id: flash; anchors.fill: parent; color: "#fff8e6"; opacity: 0; SequentialAnimation { running: v.come; NumberAnimation { target: flash; property: "opacity"; from: 0.85; to: 0; duration: 520; easing.type: Easing.OutQuad } } }
}
