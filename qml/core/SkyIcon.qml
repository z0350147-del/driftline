import QtQuick
import QtQuick.Shapes

// жива іконка погоди; малюється в клітинці 24x24 і масштабується
Item {
    id: i
    property string sky: L.t("Хмарно")
    property bool night: false
    property bool running: true
    property color tint: "#ffffff"
    readonly property bool clear: sky === L.t("Ясно")
    readonly property bool snow: sky === L.t("Сніг") || sky === L.t("Снігопад")
    readonly property bool storm: sky === L.t("Гроза")
    readonly property bool rain: sky === L.t("Дощ") || sky === L.t("Злива") || storm
    readonly property bool fog: sky === L.t("Туман")
    width: 20; height: 20
    // один годинник на всі рухи. Дрібному значку досить 12 кадрів: інакше заради нього весь час малюється ціле вікно
    property real time: 0
    readonly property bool small: width <= 40
    Timer { interval: 80; repeat: true; running: i.running && i.small && !Load.heavy; onTriggered: i.time += 0.08 }
    FrameAnimation { running: i.running && !i.small && !Load.heavy; onTriggered: i.time += frameTime }
    function loop(wait, len) { const t = time - wait; return t <= 0 ? 0 : t / len % 1 }

    Item {
        width: 24; height: 24; scale: i.width / 24; transformOrigin: Item.TopLeft

        // сонце з променями, що повільно крутяться
        Item {
            x: 2; y: 2; width: 20; height: 20; visible: i.clear && !i.night
            rotation: visible ? i.loop(0, 14) * 360 : 0
            Repeater {
                model: 8
                Item {
                    required property int index
                    anchors.centerIn: parent; rotation: index * 45
                    Rectangle { x: -1; y: -10; width: 2; height: 3; radius: 1; color: i.tint }
                }
            }
            Rectangle { anchors.centerIn: parent; width: 10 * i.width / 24; height: width; radius: width / 2; scale: 24 / i.width; color: i.tint }
        }
        Icon {
            x: 2; y: 2; visible: i.clear && i.night; name: "moon"; tint: i.tint
            rotation: visible ? 10 * Math.sin(i.loop(0, 4.8) * 2 * Math.PI) : 0
        }

        // суцільна хмара; під опадами піднята, щоб краплі не налазили
        Item {
            id: cloud
            visible: !i.clear
            width: 24; height: 14; y: i.rain || i.snow || i.fog ? 2 : 5
            x: visible ? Math.sin(i.loop(0, 4.4) * 2 * Math.PI) : 0
            // у справжньому розмірі: дрібне коло, розтягнуте масштабом, стає багатокутником
            Item {
                id: puffs
                readonly property real u: i.width / 24
                scale: 1 / u; transformOrigin: Item.TopLeft
                Rectangle { x: 2 * puffs.u; y: 6 * puffs.u; width: 20 * puffs.u; height: 8 * puffs.u; radius: height / 2; color: i.tint }
                Rectangle { x: 5 * puffs.u; y: 3 * puffs.u; width: 9 * puffs.u; height: width; radius: width / 2; color: i.tint }
                Rectangle { x: 10 * puffs.u; width: 10 * puffs.u; height: width; radius: width / 2; color: i.tint }
            }
        }

        // дощ
        Repeater {
            model: i.rain ? (i.storm ? 2 : 3) : 0
            Rectangle {
                id: drop
                required property int index
                readonly property real t: i.loop(index * 0.22, 0.7)
                x: (i.storm ? 5 + index * 13 : 6 + index * 5.5) - t * 1.5; y: 17 + t * 4
                width: 1.8; height: 4; radius: 0.9; rotation: 20; color: i.tint
                opacity: i.running ? Math.sin(Math.PI * Math.min(0.92, t + 0.08)) : 0.9
            }
        }
        // сніг: справжні сніжинки, що крутяться й повільно падають
        Repeater {
            model: i.snow ? 3 : 0
            Item {
                id: flake
                required property int index
                readonly property real t: i.loop(index * 0.6, 1.9)
                x: 6 + index * 6 + Math.sin(t * 6.28) * 1.2; y: 17 + t * 5
                opacity: i.running ? Math.sin(Math.PI * Math.min(0.92, t + 0.08)) : 0.9
                rotation: t * 120
                Repeater {
                    model: 3
                    Rectangle { required property int index; x: -3; y: -0.6; width: 6; height: 1.2; radius: 0.6; color: i.tint; rotation: index * 60 }
                }
            }
        }
        // гроза: блискавка двічі спалахує
        Shape {
            id: flash
            visible: i.storm
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"; fillColor: "#ffd60a"; PathSvg { path: "M13 11 L8 18 H11.5 L10 24 L16 16 H12.5 L15 11 Z" } }
            readonly property real t: visible ? i.loop(0, 1.66) * 1.66 : 0
            opacity: !i.running || t < 0.06 || t > 0.15 && t < 0.71 ? 1 : t < 0.15 ? 0.4 : 0.15
        }
        Repeater {
            model: i.fog ? 2 : 0
            Rectangle { required property int index; x: 4 + index * 3; y: 18 + index * 3.5; width: 14; height: 1.8; radius: 1; color: i.tint; opacity: 0.7 }
        }
    }
}
