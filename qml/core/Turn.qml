pragma Singleton
import Quickshell
import QtQuick

// черга на важку роботу: за раз будується один віджет, тож вікно не завмирає
Singleton {
    id: q
    property var line: []
    function ask(o) { line.push(o); if (!pause.running) beat.running = true }
    function leave(o) { line = line.filter(x => x !== o) }
    function rest(ms) { beat.running = false; pause.interval = ms; pause.restart() }     // панель саме їде: хай доїде плавно
    Timer { id: pause; onTriggered: beat.running = q.line.length > 0 }
    Timer { id: beat; interval: 16; repeat: true; onTriggered: { const o = q.line.shift(); if (o) o.ready = true; if (!q.line.length) running = false } }
}
