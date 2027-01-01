pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core

// скрипти віджета «Консоль». Однаковий скрипт із тим самим інтервалом виконується один раз,
// хоч би скільки віджетів (монітори, прев'ю) його показували
Singleton {
    id: c
    property var jobs: ({})

    // взяти спільний запуск; кожен take треба повернути через give
    function take(script, every) {
        const key = every + "\n" + script
        let j = jobs[key]
        if (!j) { j = maker.createObject(c, { key: key, script: script, every: every }); jobs[key] = j }
        j.refs++
        return j
    }
    function give(j) { if (j && --j.refs <= 0) { delete jobs[j.key]; j.destroy() } }
    function run(script, every) { jobs[every + "\n" + script]?.run() }

    // кольорові коди терміналу й перемальовування рядка через \r тут не потрібні
    function clean(t) {
        return t.replace(/\x1b\[[0-9;?]*[ -\/]*[@-~]|\x1b\][^\x07\x1b]*(\x07|\x1b\\)|\x1b./g, "")
            .split("\n").map(l => l.replace(/\r+$/, "").split("\r").pop().replace(/\t/g, "    ")).join("\n").replace(/\s+$/, "")
    }

    Component {
        id: maker
        Scope {
            id: j
            property string key
            property string script
            property int every: 30
            property int refs: 0
            property int users: 0       // скільки з тих віджетів зараз видно
            property string out: ""
            property int code: 0
            property bool done: false
            property real at: 0
            readonly property bool busy: !!p.running      // під час створення ще undefined
            function run() { if (!p.running) p.running = true }
            onUsersChanged: if (users > 0 && Date.now() - at >= every * 1000) run()
            Process {
                id: p
                // довше 20 с не чекаємо, і читаємо не більше 8 КБ
                command: ["timeout", "-k", "2", "20", "bash", "-c", "bash -c \"$1\" 2>&1 </dev/null | head -c 8000; exit ${PIPESTATUS[0]}", "driftline-console", j.script]
                environment: Screens.clean
                stdout: StdioCollector { onStreamFinished: j.out = c.clean(text) }
                onExited: code => { j.code = code; j.done = true; j.at = Date.now() }
            }
            Timer { interval: j.every * 1000; running: j.users > 0; repeat: true; onTriggered: j.run() }
        }
    }
}
