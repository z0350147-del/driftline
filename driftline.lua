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
local home = os.getenv("HOME") .. "/Projects/driftline/"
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

-- те саме на SUPER + ALT, якщо так звичніше
for key, call in pairs({
    C = "clipboard toggle", D = "launcher toggle", M = "music toggle", W = "wallpapers toggle", H = "settings toggle",
    B = "menu open 0", V = "menu open 0", S = "menu open 1", N = "menu open 6", L = "lock lock",
}) do own("SUPER + ALT + " .. key, ipc .. call) end
own("SUPER + D", ipc .. "launcher toggle")
own("SUPER + W", ipc .. "wallpapers toggle")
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
    own("SUPER + ALT + " .. i % 10, hl.dsp.focus({ workspace = i }))
    own("SUPER + ALT + SHIFT + " .. i % 10, hl.dsp.window.move({ workspace = i }))
end

-- вбудовані; keys.lua пишуть налаштування. Той самий список у BindsView.qml
local ok, keys = pcall(dofile, home .. "keys.lua")
if not ok or type(keys) ~= "table" then keys = {} end
for _, b in ipairs({
    { "launcher", "SUPER + SPACE", "launcher toggle" },
    { "settings", "SUPER + comma", "settings toggle" },
    { "clipboard", "SUPER + SHIFT + V", "clipboard toggle" },
    { "widgets", "SUPER + SHIFT + E", "widgets edit" },
    { "wallpapers", "SUPER + SHIFT + W", "wallpapers toggle" },
    { "music", "SUPER + SHIFT + M", "music toggle" },
    { "tray", "SUPER + T", "tray toggle" },
    { "notes", "SUPER + SHIFT + N", "menu open 3" },
    { "shot", "Print", "tools shot", { locked = true } },
    { "shotFull", "SUPER + Print", "tools shotFull", { locked = true } },
    { "ocr", "SUPER + SHIFT + T", "tools ocr" },
    { "color", "SUPER + SHIFT + C", "tools color" },
    { "emoji", "SUPER + period", "launcher emoji" },
    { "record", "SUPER + SHIFT + R", "tools record" },
    { "lock", "SUPER + SHIFT + L", "lock lock" },
    { "power", "SUPER + Escape", "power toggle" },
    { "guide", "SUPER + F1", "settings page 16" },
}) do own(keys[b[1]] or b[2], ipc .. b[3], b[4]) end

-- файловий менеджер, якщо його поставили разом з оболонкою
local files = io.open(os.getenv("HOME") .. "/.local/bin/driftline-slack")
if files then files:close(); own("SUPER + E", os.getenv("HOME") .. "/.local/bin/driftline-slack") end

pcall(dofile, home .. "colors.lua")
-- якщо оболонка впаде під час блокування, сеанс можна відновити
hl.config({ misc = { allow_session_lock_restore = true } })
pcall(dofile, home .. "userbinds.lua")

-- driftline-autostart
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'sleep 1; exec bash " .. home .. "scripts/run.sh'")
end)
