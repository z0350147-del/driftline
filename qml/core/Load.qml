pragma Singleton
import Quickshell
import QtQuick

// чи важко зараз комп'ютеру: гра, рендер, збірка. Поки важко, рухи, що грають самі собою, завмирають.
// Одного стрибка мало: треба 3 заміри поспіль, а щоб відпустити, хай буде спокійно теж 3 поспіль
Singleton {
    id: l
    property bool on: true
    property bool heavy: false
    property int run: 0
    onOnChanged: { heavy = false; run = 0 }
    function feed(cpu, gpu) {
        if (!on) return
        const turn = heavy ? cpu < 0.5 && gpu < 0.6 : cpu > 0.75 || gpu > 0.85
        run = turn ? run + 1 : 0
        if (run >= 3) { heavy = !heavy; run = 0 }
    }
}
