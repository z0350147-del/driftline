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
    readonly property bool storm: sky === L.t("Гроза")
    readonly property bool pour: sky === L.t("Злива")
    readonly property bool rain: sky === L.t("Дощ") || pour || storm
    readonly property bool blizzard: sky === L.t("Снігопад")
    readonly property bool snow: sky === L.t("Сніг") || blizzard
    readonly property bool fog: sky === L.t("Туман")
    width: 20; height: 20
    // один годинник на всі рухи. Дрібному значку досить 12 кадрів: інакше заради нього весь час малюється ціле вікно
    property real time: 0
    readonly property bool small: width <= 40
    // опадам треба частіше, а хмарам і сонцю досить ще рідшого такту
    Pace { rate: !i.running || !i.visible || !i.small || Load.heavy ? "" : i.rain ? "fast" : "slow"; onStep: ms => i.time += ms / 1000 }
    FrameAnimation { running: i.running && i.visible && !i.small && !Load.heavy; onTriggered: i.time += frameTime }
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

        // дощ; злива густіша, довша й швидша
        Repeater {
            model: i.pour ? 5 : i.storm ? 2 : i.rain ? 3 : 0
            Rectangle {
                required property int index
                // зсув у кожної краплі свій, тож і нерухома іконка не виглядає рядком
                readonly property real t: (i.time / (i.pour ? 0.5 : 0.7) + index * (i.pour ? 0.4 : 0.69)) % 1
                x: (i.pour ? 3.5 + index * 4.1 : i.storm ? 5 + index * 13 : 6 + index * 5.5) - t * (i.pour ? 2.2 : 1.5); y: (i.pour ? 16.2 : 17) + t * (i.pour ? 3 : 4)
                width: i.pour ? 1.7 : 1.8; height: i.pour ? 6.4 : 4; radius: 0.9; rotation: 20; color: i.tint; antialiasing: true
                opacity: 0.35 + 0.65 * Math.sin(Math.PI * t)
            }
        }
        // сніг: сніжинки повільно падають, погойдуючись; у снігопаді їх більше
        Repeater {
            model: i.blizzard ? 5 : i.snow ? 3 : 0
            Item {
                id: flake
                required property int index
                readonly property real t: (i.time / 2.8 + index * (i.blizzard ? 0.4 : 0.36)) % 1
                readonly property real u: i.width / 24
                readonly property real arm: (i.blizzard ? 4.3 : 5.6) * u
                // у справжньому розмірі, як і хмара; гілочки лише там, де їх видно
                scale: 1 / u; rotation: 14 * Math.sin(t * 6.28 + index)
                x: (i.blizzard ? 3.5 + index * 4.2 : 5.5 + index * 6.5) + Math.sin(t * 6.28 + index) * 0.8; y: 18.5 + t * 4
                opacity: Math.min(1, 0.2 + t * 5, 0.2 + (1 - t) * 4)
                Repeater {
                    model: 6
                    Item {
                        id: ray
                        required property int index
                        rotation: index * 60
                        Rectangle { x: -width / 2; y: -flake.arm / 2; width: Math.max(1, 0.85 * flake.u); height: flake.arm / 2; radius: width / 2; color: i.tint; antialiasing: true }
                        Repeater {
                            model: i.small ? 0 : [-1, 1]
                            Rectangle { required property int modelData; x: -width / 2; y: -flake.arm * 0.3 - height; width: 0.6 * flake.u; height: flake.arm * 0.2; radius: width / 2; color: i.tint; antialiasing: true; transformOrigin: Item.Bottom; rotation: modelData * 50 }
                        }
                    }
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
