import Quickshell
import Quickshell.Io
import QtQuick
import qs.qml.core
import qs.qml.settings
import qs.qml.widgets

// налаштування ззовні, ними користується і ШІ: qs ipc call config describe | check <ключ> <JSON> | apply <ключ> <JSON>
// пункти, варіанти й межі ті самі, що у вікні налаштувань (SettingsKit)
Scope {
    id: api
    property var s       // корінь оболонки: пише теж вона, тим самим save(), що й вікно
    property var cfg

    FileView { id: themeList; path: Quickshell.shellPath("assets/themes.txt"); blockLoading: true }
    readonly property var closed: ["aiFree", "aiRisky"]
    function themes() { return themeList.text().trim().split("\n").map(l => l.split("|")) }

    function items() {
        const out = [], seen = {}
        const add = (key, title, type, value, more) => { if (!seen[key]) { seen[key] = true; out.push(Object.assign({ key: key, title: title, type: type, value: value }, more)) } }
        const bool = (key, title) => add(key, title, "bool", cfg[key])
        const pick = (key, title, value, list) => add(key, title, "choice", value, { choices: list })
        const num = (key, title, min, max, dec) => add(key, title, "number", cfg[key], { min: min, max: max, dec: dec })
        const swap = l => l.map(c => [c[1], c[0]])   // у вікні [назва, значення], тут [значення, назва]

        const rows = themes(), mine = s.themeRow().split("|").slice(1).join("|").toLowerCase()
        const now = cfg.matugen ? "matugen" : rows.find(t => t.slice(1, 4).join("|").toLowerCase() === mine)?.[0] ?? "custom"
        pick("theme", L.t("Теми"), now, [["matugen", L.t("Зі шпалери")]].concat(rows.map(t => [t[0], t[0]])))
        add("autoTheme", L.t("День і ніч"), "bool", cfg.autoTheme)
        add("wallpaper", L.t("Шпалери"), "image", cfg.wallpaper, { note: "full path to a picture, or \"random\"" })

        for (const o of SettingsKit.options) {
            // дозволи ШІ міняє лише людина у вікні налаштувань: інакше він міг би дозволити собі все сам
            if (api.closed.indexOf(o.key) >= 0) continue
            if (o.type === "flag") bool(o.key, o.title)
            else if (o.type === "choice") pick(o.key, o.title, cfg[o.key], swap(o.choices))
            else if (o.type === "slider") num(o.key, o.title, o.min, o.max, o.dec)
            else if (o.type === "fx") pick("wallAnim", o.title, cfg.wallAnim, swap(SettingsKit.fx))
            else if (o.type === "stepper") num(o.key, o.title, 3, 10, 0)
            else if (o.type === "toggle") add(o.key, o.title, "bool", cfg.columns.indexOf(o.key) >= 0, { column: true })
            else if (o.type === "passpick") pick(o.key, o.title, cfg.lockPass, [["shapes", L.t("Фігурки")], ["dots", L.t("Крапки")], ["wave", L.t("Хвиля")], ["line", L.t("Лінія")], ["code", L.t("Шифр")], ["hide", L.t("Без сліду")]])
            else if (o.type === "city") add("city", o.title, "place", cfg.city, { note: "{\"city\": name, \"lat\": number, \"lon\": number}" })
            else if (o.type === "lockpick") add("lockWall", o.title, "image", cfg.lockWall, { note: "full path to a picture, or \"\" to use the desktop one" })
        }
        for (const t of WidgetKit.types) add("widget:" + t.id, L.t("Віджети на робочому столі") + ": " + t.name, "bool", cfg.widgets.some(w => w.type === t.id))
        pick("cursorLook", L.t("Курсор"), cfg.cursorLook, Cursors.list)
        pick("eqPreset", L.t("Еквалайзер"), cfg.eqPreset, s.eq.presets.map(p => [p[0], L.t(p[0])]))
        num("eqBass", L.t("Бас"), 0, 12, 1)
        add("nick", L.t("Ім’я"), "text", cfg.nick)
        add("tag", L.t("Підпис"), "text", cfg.tag)
        if (cfg.presets.length) pick("look", L.t("Збережені"), "", cfg.presets.map(p => [p.name, p.name]))
        return out
    }

    // повертає { item, v } або { error }
    function read(key, json) {
        const item = items().find(o => o.key === key)
        if (!item) return { error: "There is no setting " + key + ". Call describe for the list." }
        json = json.trim()
        let v
        try { v = JSON.parse(json) } catch (e) { v = json }
        if (item.type === "number" && typeof v === "string" && v.trim() !== "") v = Number(v)
        if (item.type === "bool") return typeof v === "boolean" ? { item: item, v: v } : { error: key + " takes true or false." }
        if (item.type === "choice") {
            const c = item.choices.find(c => c[0] === v) ?? item.choices.find(c => String(c[0]).toLowerCase() === String(v).toLowerCase() || String(c[1]).toLowerCase() === String(v).toLowerCase())
            return c ? { item: item, v: c[0] } : { error: key + " takes one of: " + item.choices.map(c => c[0]).join(", ") }
        }
        if (item.type === "number") {
            const f = Math.pow(10, item.dec ?? 0)
            return typeof v === "number" && v >= item.min && v <= item.max ? { item: item, v: Math.round(v * f) / f } : { error: key + " takes a number from " + item.min + " to " + item.max + "." }
        }
        if (item.type === "place")
            return v && typeof v.city === "string" && v.city.trim() && typeof v.lat === "number" && typeof v.lon === "number" && Math.abs(v.lat) <= 90 && Math.abs(v.lon) <= 180
                ? { item: item, v: { city: v.city.trim().slice(0, 60), lat: v.lat, lon: v.lon } } : { error: key + " takes " + item.note }
        if (item.type === "image")
            return typeof v === "string" && (v === "" && key === "lockWall" || v === "random" && key === "wallpaper" || /^\/.*\.(jpe?g|png|webp)$/i.test(v))
                ? { item: item, v: v } : { error: key + " takes a " + item.note }
        return typeof v === "string" && v.length <= 60 ? { item: item, v: v } : { error: key + " takes a short text." }
    }

    function show(item, v) {
        if (item.type === "bool") return v ? L.t("Увімкнено") : L.t("Вимкнено")
        if (item.type === "choice") return String(item.choices.find(c => c[0] === v)?.[1] ?? v)
        if (item.type === "place") return typeof v === "string" ? v : v.city
        return v === "" ? "—" : String(v)
    }

    function put(item, v) {
        const key = item.key
        if (key === "theme") {
            if (v === "matugen") s.save("_matugen", true)
            else s.applyTheme(themes().find(t => t[0] === v), false)
        }
        else if (key === "autoTheme") s.save("_autoTheme", v)
        else if (key === "wallpaper") s.save(v === "random" ? "_wallRandom" : "_setwall", v)
        else if (key === "city") s.save("_place", v)
        else if (key === "look") s.save("_presetLoad", cfg.presets.findIndex(p => p.name === v))
        else if (key.startsWith("widget:")) { if (v !== item.value) s.save("_widget", key.slice(7)) }
        else if (item.column) s.save("columns", cfg.columns.filter(c => c !== key).concat(v ? [key] : []))
        else if (key === "eqPreset") { const g = s.eq.presets.find(p => p[0] === v)[1]; s.eq.set(g); s.save("eqPreset", v); s.save("eqGains", g.slice()) }
        else s.save(key, v)
    }

    IpcHandler {
        target: "config"
        function describe(): string { return JSON.stringify(api.items()) }
        // check нічого не міняє: лише каже, що саме зміниться
        function check(key: string, value: string): string {
            const r = api.read(key, value)
            return JSON.stringify(r.error ? r : { title: r.item.title, from: api.show(r.item, r.item.value), to: api.show(r.item, r.v), same: r.item.value === r.v })
        }
        function apply(key: string, value: string): string {
            const r = api.read(key, value)
            if (r.error) return JSON.stringify(r)
            const from = api.show(r.item, r.item.value)
            api.put(r.item, r.v)
            // після зміни мови назви вже новою мовою
            const item = api.items().find(o => o.key === key) ?? r.item
            return JSON.stringify({ title: item.title, from: from, to: api.show(item, r.v) })
        }
    }
}
