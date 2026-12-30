import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.qml.core

// як частина замка виглядає в редакторі: ті самі розміри й кольори, але без дії
Item {
    id: sm
    property var src            // звідки брати lockLook: cfg або набір
    property var cfg
    property var s
    property string part
    property bool live: true
    readonly property color a: cfg.color1
    readonly property color b: LockKit.second(a)
    readonly property var o: LockKit.saved(src, part)
    readonly property color ink: LockKit.ink(o.paint ?? 0, a)
    readonly property string day: L.loc.toString(s.now, "dddd, d MMMM")
    readonly property int hr: s.now.getHours()
    readonly property string hello: (hr < 5 || hr >= 23 ? L.t("Доброї ночі") : hr < 12 ? L.t("Доброго ранку") : hr < 18 ? L.t("Добрий день") : L.t("Добрий вечір")) + ", " + (cfg.nick || Quickshell.env("USER"))
    component Card: Rectangle { color: "#b30d0b14"; border { width: 1; color: "#26ffffff" } }
    Loader {
        anchors.centerIn: parent
        sourceComponent: ({ pill: pill, date: date, dateIn: date, clock: clock, clockIn: clock, thread: thread, hint: hint, face: face, hello: hello, tag: tag, pass: pass, music: music, power: power })[sm.part] ?? null
    }
    Component { id: pill; Rectangle { width: row.width + 40; height: 42; radius: 21; color: "#000000"; Row { id: row; anchors.centerIn: parent; spacing: 14; Icon { name: "lock"; tint: "#ffffff" } LockText { anchors.verticalCenter: parent.verticalCenter; text: L.t("Заблоковано"); font.bold: true } } } }
    Component { id: date; LockText { color: LockKit.ink(LockKit.saved(sm.src, "date").paint ?? 0, sm.a); text: sm.day.charAt(0).toUpperCase() + sm.day.slice(1) + "  ·  " + sm.s.temp; font { pixelSize: 30; weight: Font.DemiBold; letterSpacing: 1 } } }
    Component { id: clock; LockClock { live: false; look: LockKit.look(sm.src); ink: LockKit.ink(LockKit.saved(sm.src, "clock").paint ?? 0, sm.a); a: sm.a; b: sm.b; hm: Qt.formatTime(sm.s.now, "HHmm") } }
    Component { id: thread; LockLine { width: sm.width; height: 240; c1: sm.a; c2: sm.b; visible: sm.live } }
    Component { id: hint; Column { spacing: 6
        LockText { anchors.horizontalCenter: parent.horizontalCenter; text: "⌃"; color: sm.ink; font.pixelSize: 24 }
        LockText { anchors.horizontalCenter: parent.horizontalCenter; text: sm.o.text || L.t("Натисни будь-яку клавішу або клікни"); color: sm.ink; font { pixelSize: 17; letterSpacing: 0.5 } } } }
    Component { id: face; Item { width: 380; height: 380
        Orbits { anchors.fill: parent; c1: sm.a; c2: sm.b; visible: sm.live }
        ClippingRectangle { anchors.centerIn: parent; width: 148; height: 148; radius: 74; color: "#1a1426"
            LockText { anchors.centerIn: parent; text: String(sm.cfg.nick || Quickshell.env("USER")).charAt(0).toUpperCase(); font { pixelSize: 60; weight: Font.Light } visible: im.status !== Image.Ready }
            Image { id: im; anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 400; source: "file://" + encodeURI(sm.cfg.avatar || Quickshell.env("HOME") + "/.face").replace(/#/g, "%23").replace(/\?/g, "%3F") } } } }
    Component { id: hello; LockText { text: sm.o.text || sm.hello; color: sm.ink; font { pixelSize: 30; weight: Font.DemiBold } } }
    Component { id: tag; LockText { text: sm.o.text || sm.cfg.tag || L.t("Підпис"); color: sm.ink; opacity: sm.o.paint ? 1 : 0.6 } }
    Component { id: pass; Item { width: 560; height: 180
        Rectangle { width: 560; height: 80; radius: 40; color: "#a60d0b14"; border { width: 1.5; color: "#40ffffff" }
            Rectangle { x: 12; y: 12; width: 56; height: 56; radius: 28; color: "#14ffffff"; Icon { anchors.centerIn: parent; width: 24; height: 24; name: "eye"; tint: "#ffffff" } }
            LockText { anchors.centerIn: parent; text: L.t("Пароль"); opacity: 0.5; font.pixelSize: 18 }
            Rectangle { x: 492; y: 12; width: 56; height: 56; radius: 28; color: "#14ffffff"; Icon { anchors.centerIn: parent; width: 26; height: 26; name: "arrow"; tint: "#ffffff" } } }
        LockText { anchors.horizontalCenter: parent.horizontalCenter; y: 100; text: L.t("Введи пароль від системи"); font { pixelSize: 16; weight: Font.Medium } }
        Card { anchors.horizontalCenter: parent.horizontalCenter; y: 140; width: 140; height: 40; radius: 20; Icon { anchors.centerIn: parent; name: "keys"; tint: sm.a } } } }
    Component { id: music; Card { width: 390; height: 96; radius: 28
        Rectangle { x: 14; y: 14; width: 68; height: 68; radius: 18; color: "#2a2138"; Icon { anchors.centerIn: parent; width: 28; height: 28; name: "note"; tint: sm.a } }
        LockText { x: 98; y: 16; width: 274; elide: Text.ElideRight; text: sm.s.player?.trackTitle || L.t("Без назви"); font.bold: true }
        LockText { x: 98; y: 36; width: 274; elide: Text.ElideRight; text: sm.s.player?.trackArtist || L.t("Видно, коли щось грає"); opacity: 0.65; font.pixelSize: 12 }
        Row { x: 100; y: 62; spacing: 22; Repeater { model: ["prev", "play", "next"]; Icon { required property string modelData; width: 18; height: 18; name: modelData; tint: "#ffffff" } } } } }
    Component { id: power; Column { spacing: 6
        LockText { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Затисни, щоб спрацювало"); font.pixelSize: 11; opacity: 0.5 }
        Row { spacing: 8; Repeater { model: [["moon", L.t("Сон")], ["restart", L.t("Перезапуск")], ["power", L.t("Вимкнути")]]
            Item { id: pw; required property var modelData; width: 92; height: 96
                Card { anchors.horizontalCenter: parent.horizontalCenter; width: 66; height: 66; radius: 33; Icon { anchors.centerIn: parent; width: 26; height: 26; name: pw.modelData[0]; tint: "#ffffff" } }
                LockText { anchors.horizontalCenter: parent.horizontalCenter; y: 76; text: pw.modelData[1]; font.pixelSize: 12; opacity: 0.75 } } } } } }
}
