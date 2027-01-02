pragma Singleton
import Quickshell
import QtQuick

// спільний такт дрібних рухів, користуйся ним через Pace. Один на всіх: вікно малюється раз на такт, а не окремо
// заради кожної дрібниці. Саме Timer, а не Animation: поки йде хоч одна Animation, Qt малює всі вікна на кожному кадрі
Singleton {
    id: b
    property int fine: 0           // скільком треба 25 кадрів на секунду
    property int fast: 0           // скільком 12
    property int slow: 0           // скільком досить 6
    property int n: 0
    signal tick(int n)
    signal frame(real ms)          // на найвищому рівні такту нема: кожен кадр екрана
    readonly property bool on: fine + fast + slow > 0
    readonly property int part: fine > 0 ? 1 : fast > 0 ? 2 : 4
    Timer { interval: 40 * b.part; repeat: true; running: b.on && !Load.high
        onTriggered: { b.n = (Math.floor(b.n / b.part) + 1) * b.part % 4000; b.tick(b.n) } }
    FrameAnimation { running: b.on && Load.high; onTriggered: b.frame(Math.min(100, frameTime * 1000)) }
}
