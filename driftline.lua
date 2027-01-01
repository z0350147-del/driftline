-- Швидкість: менше число = швидше (1 = 100 мс)
local speed = 5

hl.curve("drift", { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.curve("pop",   { type = "bezier", points = { {0.34, 1.45}, {0.64, 1} } })
hl.curve("line",  { type = "bezier", points = { {0, 0}, {1, 1} } })

hl.config({
    animations = { enabled = true },
    general = {
        border_size = 2,
        col = {
            active_border = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
        },
    },
    decoration = { rounding = 18 },
})

local function anim(leaf, k, curve, style)
    hl.animation({ leaf = leaf, enabled = true, speed = speed * k, bezier = curve, style = style })
end

anim("windowsIn",   1,   "pop",   "popin 70%")
anim("windowsOut",  0.7, "drift", "popin 80%")
anim("windowsMove", 1,   "drift")
anim("fade",        0.8, "drift")
anim("layers",      0.9, "pop",   "popin 85%")
anim("workspaces",  1.2, "drift", "slidefade 25%")
anim("border",      2,   "drift")
-- ── клавіші ──
-- тека оболонки: де лежить цей файл, навіть якщо в конфігу на нього лише посилання
local home = os.getenv("HOME") .. "/.config/driftline/"
pcall(function()
    local p = io.popen("readlink -f '" .. debug.getinfo(1, "S").source:sub(2) .. "'")
    local dir = p:read("l"):match("^(/.*/)"); p:close()
    local f = io.open(dir .. "shell.qml"); if f then f:close(); home = dir end
end)
local ipc = "qs -p " .. home .. " ipc call "

-- комбінацію міг зайняти інший конфіг: спершу звільняємо
local function own(key, action, opts)
    pcall(hl.unbind, key)
    hl.bind(key, type(action) == "string" and hl.dsp.exec_cmd(action) or action, opts)
end

-- ── вікна, столи, програми, музика: повний набір клавіш ──
-- На новому встановленні стоїть одразу. У кого оболонка вже була, у того лишаються свої клавіші,
-- а ввімкнути набір можна в налаштуваннях, «Клавіші»; відповідь лежить у base.lua
local function there(path) local f = io.open(path); if f then f:close() end; return f ~= nil end
local known, full = pcall(dofile, home .. "base.lua")
if not known then full = not there(home .. "settings.json") end
-- кілька моніторів: стіл відкривається там, де людина зараз, а не перекидає на монітор, де він був.
-- Вимикається в налаштуваннях, «Клавіші»; відповідь лежить у desks.lua
local asked, here = pcall(dofile, home .. "desks.lua")
if not asked then here = true end
local function desk(i) return hl.dsp.focus({ workspace = i, on_current_monitor = here or nil }) end
if full == true then
    local open = "bash " .. home .. "scripts/open.sh "
    local move = hl.dsp.window
    own("SUPER + Q", open .. "terminal")
    own("SUPER + E", open .. "files")
    own("SUPER + F", open .. "browser")
    own("SUPER + R", ipc .. "launcher toggle")
    own("SUPER + C", move.close())
    own("SUPER + V", move.float({ action = "toggle" }))
    own("SUPER + P", move.pseudo())
    own("SUPER + J", hl.dsp.layout("togglesplit"))
    own("SUPER + S", hl.dsp.workspace.toggle_special("magic"))
    own("SUPER + M", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")
    own("SUPER + SHIFT + S", 'area=$(slurp) && grim -g "$area" - | wl-copy -t image/png')
    own("SUPER + mouse_down", hl.dsp.focus({ workspace = here and "m+1" or "e+1" }))
    own("SUPER + mouse_up", hl.dsp.focus({ workspace = here and "m-1" or "e-1" }))
    for i = 1, 10 do
        own("SUPER + " .. i % 10, desk(i))
        own("SUPER + SHIFT + " .. i % 10, move.move({ workspace = i }))
    end
    for _, mod in ipairs({ "SUPER", "SUPER + ALT" }) do
        own(mod .. " + mouse:272", move.drag(), { mouse = true })
        own(mod .. " + mouse:273", move.resize(), { mouse = true })
        for _, d in ipairs({ "Left", "Right", "Up", "Down" }) do own(mod .. " + " .. d, hl.dsp.focus({ direction = d:lower() })) end
    end
    for d, by in pairs({ Left = { -50, 0 }, Right = { 50, 0 }, Up = { 0, -50 }, Down = { 0, 50 } }) do
        own("SUPER + ALT + SHIFT + " .. d, move.resize({ x = by[1], y = by[2], relative = true }), { repeating = true })
        own("SUPER + ALT + CTRL + " .. d, move.move({ direction = d:sub(1, 1):lower() }))
    end
    own("SUPER + ALT + Q", move.close())
    own("SUPER + ALT + CTRL + F", move.fullscreen({ mode = "maximized", action = "toggle" }))
    own("SUPER + ALT + SHIFT + F", move.float({ action = "toggle" }))
    own("SUPER + ALT + RETURN", open .. "terminal")
    own("SUPER + ALT + E", open .. "files")
    own("SUPER + ALT + F", open .. "browser")
    own("SUPER + ALT + SPACE", ipc .. "player toggle", { locked = true })
    own("XF86AudioPlay", ipc .. "player toggle", { locked = true })
    own("XF86AudioPause", ipc .. "player toggle", { locked = true })
    own("XF86AudioNext", ipc .. "player next", { locked = true })
    own("XF86AudioPrev", ipc .. "player prev", { locked = true })
elseif here then
    -- клавіші свої: міняємо лише звичайні «SUPER + цифра» зі зразка Hyprland або коли людина сама ввімкнула
    local said = ""
    pcall(function() local p = io.popen("bash '" .. home .. "scripts/desks.sh' '" .. home .. "'"); said = p:read("a"); p:close() end)
    if said:find("here") then for i = 1, 10 do own("SUPER + " .. i % 10, desk(i)) end end
    if said:find("wheel") then
        own("SUPER + mouse_down", hl.dsp.focus({ workspace = "m+1" }))
        own("SUPER + mouse_up", hl.dsp.focus({ workspace = "m-1" }))
    end
end

-- те саме на SUPER + ALT, якщо так звичніше
for key, call in pairs({
    C = "clipboard toggle", D = "launcher toggle", M = "music toggle", W = "wallpapers toggle", H = "settings toggle",
    B = "menu open 0", V = "menu open 0", S = "menu open 1", N = "menu open 6", L = "lock lock",
}) do own("SUPER + ALT + " .. key, ipc .. call) end
own("SUPER + SPACE", ipc .. "launcher toggle")
own("SUPER + SHIFT + W", ipc .. "wallpapers toggle")
own("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", { repeating = true, locked = true })
own("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", { repeating = true, locked = true })
own("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
own("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", { locked = true })
own("XF86MonBrightnessUp", ipc .. "tools brighter 10", { repeating = true, locked = true })
own("XF86MonBrightnessDown", ipc .. "tools brighter -10", { repeating = true, locked = true })
own("XF86PowerOff", ipc .. "power toggle")
own("SHIFT + Print", ipc .. "tools video")
own("SUPER + SHIFT + Print", ipc .. "tools shotFull", { locked = true })
for i = 1, 10 do
    own("SUPER + ALT + " .. i % 10, desk(i))
    own("SUPER + ALT + SHIFT + " .. i % 10, hl.dsp.window.move({ workspace = i }))
end

-- вбудовані; keys.lua пишуть налаштування. Той самий список у BindsView.qml
local ok, keys = pcall(dofile, home .. "keys.lua")
if not ok or type(keys) ~= "table" then keys = {} end
local built = {
    { "launcher", "SUPER + D", "launcher toggle" },
    { "settings", "SUPER + comma", "settings toggle" },
    { "clipboard", "SUPER + SHIFT + V", "clipboard toggle" },
    { "widgets", "SUPER + SHIFT + E", "widgets edit" },
    { "wallpapers", "SUPER + W", "wallpapers toggle" },
    { "music", "SUPER + SHIFT + M", "music toggle" },
    { "tray", "SUPER + T", "tray toggle" },
    { "notes", "SUPER + SHIFT + N", "menu open 3" },
    { "voice", "SUPER + SHIFT + A", "voice toggle" },
    { "shot", "Print", "tools shot", { locked = true } },
    { "shotFull", "SUPER + Print", "tools shotFull", { locked = true } },
    { "ocr", "SUPER + SHIFT + T", "tools ocr" },
    { "color", "SUPER + SHIFT + C", "tools color" },
    { "emoji", "SUPER + period", "launcher emoji" },
    { "record", "SUPER + SHIFT + R", "tools record" },
    { "lock", "SUPER + SHIFT + L", "lock lock" },
    { "power", "SUPER + Escape", "power toggle" },
    { "guide", "SUPER + F1", "settings page 16" },
}
-- спершу типові, тоді змінені людиною: її вибір завжди сильніший
for _, b in ipairs(built) do if not keys[b[1]] then own(b[2], ipc .. b[3], b[4]) end end
-- порожній рядок: людина прибрала клавішу
for _, b in ipairs(built) do if keys[b[1]] and keys[b[1]] ~= "" then own(keys[b[1]], ipc .. b[3], b[4]) end end

-- файловий менеджер, якщо його поставили разом з оболонкою
local files = io.open(os.getenv("HOME") .. "/.local/bin/driftline-slack")
if files then
    files:close(); own("SUPER + E", os.getenv("HOME") .. "/.local/bin/driftline-slack")
    hl.env("GTK_USE_PORTAL", "1")   -- щоб Firefox і програми на GTK вибирали файли теж у ньому
end

-- клавіші, які людина прибрала зовсім, чиї б вони не були; пишуть налаштування
local okOff, off = pcall(dofile, home .. "off.lua")
if okOff and type(off) == "table" then for _, k in ipairs(off) do pcall(hl.unbind, k) end end
-- розкладки клавіатури, якщо їх вибрали в налаштуваннях
pcall(dofile, home .. "kb.lua")

pcall(dofile, home .. "colors.lua")
-- перехід між столами з налаштувань; має йти після anim() вище
pcall(dofile, home .. "anim.lua")
-- якщо оболонка впаде під час блокування, сеанс можна відновити
hl.config({ misc = { allow_session_lock_restore = true } })
pcall(dofile, home .. "userbinds.lua")

-- driftline-autostart
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'sleep 1; exec bash " .. home .. "scripts/run.sh'")
end)
