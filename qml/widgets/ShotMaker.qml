import QtQuick
import qs.qml.lock

// малює набори за краєм екрана, по одному віджету, і зберігає картинками (див. Shots)
Item {
    id: m
    property var cfg
    property var s
    property var h
    property bool may: true         // не під час гри, редагування чи блокування
    readonly property string era: Shots.era(cfg)
    readonly property var job: ready && Shots.known ? Shots.all.find(j => j.lock === Shots.lock && missing(j)) ?? Shots.all.find(missing) ?? null : null
    function missing(j) { return !Shots.have[Shots.file(j.set, j.lock, era)] }
    readonly property var parts: job ? WidgetSets.list(job.set, job.lock, 1920, 1080) : []
    readonly property int total: job ? parts.length + (job.lock ? 1 : 0) : 0
    property int built: 0
    property bool ready: false
    x: -4000; width: 1920; height: 1080; visible: job !== null
    // тему могли ще перебирати: чекаємо, поки все вляжеться
    Timer { id: calm; interval: Shots.open || m.hurry ? 500 : 8000; running: true; onTriggered: m.ready = true }
    // мову змінюють один раз, а не перебирають: малюємо одразу, поки людина не дійшла до сторінки
    readonly property string lang: cfg.lang
    property bool hurry: false
    onLangChanged: hurry = true
    onEraChanged: { ready = false; calm.restart() }
    onJobChanged: { if (!job && ready) hurry = false; built = 0; shoot.stop(); again.stop() }
    Timer { interval: Shots.open ? 50 : m.hurry ? 90 : 260; repeat: true; running: m.may && m.job !== null && m.built < m.total; onTriggered: if (++m.built === m.total) shoot.restart() }
    // віджети з'являються м'яко, обкладинки довантажуються: даємо їм мить
    Timer { id: shoot; interval: 480; onTriggered: {
        if (!m.may) { restart(); return }
        const j = m.job, lang = m.cfg.lang, name = j ? Shots.file(j.set, j.lock, m.era) : ""
        if (j) m.grabToImage(r => { r.saveToFile(Shots.dir + "/" + name); Shots.made(j.set, j.lock, name, lang) }, Qt.size(738, 415))
        again.restart()
    } }
    // стіл був повністю закритий, і знімок не прийшов: пробуємо ще
    Timer { id: again; interval: 4000; onTriggered: if (m.job && m.built >= m.total && !shoot.running) shoot.restart() }
    Loader { anchors.fill: parent; active: m.job?.lock === true && m.built > 0; sourceComponent: LockParts { src: ({ lockLook: m.job?.set.look ?? {}, lockClock: true, lockWidgets: (m.job?.set.lock ?? []).map(o => ({ type: o[0] })) }); cfg: m.cfg; s: m.s; live: false } }
    Repeater { model: m.parts
        Loader { id: one; required property var modelData; required property int index; x: modelData.x; y: modelData.y; active: m.built > index + (m.job?.lock ? 1 : 0)
            sourceComponent: WidgetFace { cfg: m.cfg; s: m.s; h: m.h; d: one.modelData; live: false; enabled: false } } }
}
