// driftai — плагін Hyprland: другий «гравець» зі своїм курсором і клавіатурою на окремому воркспейсі.
// Ввід іде просто в програми того воркспейсу, повз курсор і фокус людини; стіл не треба показувати на екрані.
// Збирається й вантажиться scripts/driftai.py під ту версію Hyprland, що зараз працює. Команди: hyprctl driftai …
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <fcntl.h>
#include <fstream>
#include <ranges>
#include <sstream>
#include <sys/stat.h>
#include <unistd.h>
#include <linux/input-event-codes.h>
#include <wayland-server-core.h>
#include <wayland-server-protocol.h>

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowBackend.hpp>
#include <hyprland/src/desktop/view/window/WindowMetadata.hpp>
#include <hyprland/src/desktop/view/Popup.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/state/workspace/Resolver.hpp>
#include <hyprland/src/state/workspace/State.hpp>
#include <hyprland/src/workspace/HLWorkspace.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/protocols/core/Seat.hpp>
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopTimer.hpp>
#include <hyprland/src/devices/IKeyboard.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/helpers/time/Time.hpp>

using Desktop::View::CWindow;

namespace {
    using Clock = std::chrono::steady_clock;

    HANDLE                     g_handle = nullptr;
    PHLWORKSPACE               g_ws;                 // стіл ШІ; порожньо — вимкнено
    Vector2D                   g_pos;                // курсор ШІ, глобальні логічні координати
    PHLWINDOWREF               g_kbWin;              // вікно, куди ШІ друкує
    Clock::time_point          g_acted{};
    Clock::time_point          g_clickUntil{};
    Clock::time_point          g_expectUntil{};
    Clock::time_point          g_watchUntil{}; // доки віконце з видом на стіл показане
    pid_t                      g_clickPid = 0;
    std::string                g_expectClass;
    SP<CEventLoopTimer>        g_frames;
    CHyprSignalListener        g_open;
    CFunctionHook*             g_grabHook     = nullptr;
    CFunctionHook*             g_activateHook = nullptr;

    typedef void (*TGrab)(void*, SP<CXDGPopupResource>);
    typedef void (*TActivate)(CWindow*, bool);

    uint32_t nowMs() {
        return Time::millis(Time::steadyNow());
    }

    bool recently(std::chrono::seconds s) {
        return Clock::now() - g_acted < s;
    }

    std::string lower(std::string s) {
        std::ranges::transform(s, s.begin(), [](unsigned char c) { return std::tolower(c); });
        return s;
    }

    // ── хто де ──────────────────────────────────────────────────────────────

    bool onDesk(const PHLWINDOW& w) {
        return g_ws && w && w->mapped() && w->m_workspace == g_ws;
    }

    struct SHit {
        PHLWINDOW              window;
        SP<CWLSurfaceResource> surface;
        Vector2D               local;
    };

    bool hit(const Vector2D& pos, SHit& out, std::string& why) {
        const auto w = Desktop::viewState()->hitTest().windowAtWorkspace(pos, g_ws, Desktop::View::ALLOW_FLOATING | Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS);
        if (!onDesk(w)) {
            why = "nowindow";
            return false;
        }
        if (w->backend().isX11()) {
            why = "x11";
            return false;
        }
        Vector2D local;
        const auto surf = Desktop::viewState()->hitTest().windowSurfaceAt(pos, w, local);
        if (!surf || !surf->client()) {
            why = "nowindow";
            return false;
        }
        out = {w, surf, local};
        return true;
    }

    PHLWINDOW keyboardWindow() {
        if (auto w = g_kbWin.lock(); onDesk(w))
            return w;
        if (auto w = g_ws->getLastFocusedWindow(); onDesk(w))
            return w;
        for (const auto& w : Desktop::viewState()->windows() | std::views::reverse) {
            if (onDesk(w))
                return w;
        }
        return nullptr;
    }

    // ── wl_seat програми ────────────────────────────────────────────────────

    struct SSeats {
        std::vector<SP<CWLPointerResource>>  pointers;
        std::vector<SP<CWLKeyboardResource>> keyboards;
        std::vector<wl_resource*>            rawKeyboards;
    };

    SSeats seatsOf(wl_client* client) {
        SSeats s;
        wl_client_for_each_resource(
            client,
            [](wl_resource* r, void* data) {
                auto*       seats = static_cast<SSeats*>(data);
                const char* cls   = wl_resource_get_class(r);
                if (!std::strcmp(cls, "wl_keyboard"))
                    seats->rawKeyboards.push_back(r);
                if (std::strcmp(cls, "wl_seat"))
                    return WL_ITERATOR_CONTINUE;
                const auto seat = CWLSeatResource::fromResource(r);
                if (!seat)
                    return WL_ITERATOR_CONTINUE;
                for (const auto& p : seat->m_pointers) {
                    if (p)
                        seats->pointers.push_back(p.lock());
                }
                for (const auto& k : seat->m_keyboards) {
                    if (k)
                        seats->keyboards.push_back(k.lock());
                }
                return WL_ITERATOR_CONTINUE;
            },
            &s);
        return s;
    }

    // Програма може бути спільною: людина зараз у її вікні на своєму столі. Тоді після дії повертаємо фокус, як було.
    bool userPointerIn(wl_client* c) {
        const auto s = g_pSeatManager->m_state.pointerFocus.lock();
        return s && s->client() == c;
    }

    bool userKeyboardIn(wl_client* c) {
        const auto s = g_pSeatManager->m_state.keyboardFocus.lock();
        return s && s->client() == c;
    }

    void pointerEnter(const SSeats& s, const SP<CWLSurfaceResource>& surf, const Vector2D& local) {
        for (const auto& p : s.pointers) {
            p->sendEnter(surf, local); // якщо вже тут — нічого; якщо на іншій поверхні — спершу сам вийде
            p->sendMotion(nowMs(), local);
            p->sendFrame();
        }
    }

    void pointerRestore(const SSeats& s) {
        const auto surf = g_pSeatManager->m_state.pointerFocus.lock();
        if (!surf)
            return;
        const auto view = Desktop::View::CWLSurface::fromResource(surf);
        const auto box  = view ? view->getSurfaceBoxGlobal() : std::nullopt;
        const auto local = box ? g_pInputManager->getMouseCoordsInternal() - box->pos() : Vector2D{};
        for (const auto& p : s.pointers) {
            p->sendLeave();
        }
        pointerEnter(s, surf, local);
    }

    void userModifiers(uint32_t& depressed, uint32_t& latched, uint32_t& locked, uint32_t& group) {
        const auto kb = g_pSeatManager->m_keyboard.lock();
        depressed = kb ? kb->m_modifiersState.depressed : 0;
        latched   = kb ? kb->m_modifiersState.latched : 0;
        locked    = kb ? kb->m_modifiersState.locked : 0;
        group     = kb ? kb->m_modifiersState.group : 0;
    }

    void keyboardEnter(const SSeats& s, const SP<CWLSurfaceResource>& surf) {
        wl_array keys;
        wl_array_init(&keys);
        for (const auto& k : s.keyboards) {
            k->sendEnter(surf, &keys);
            k->sendMods(0, 0, 0, 0);
        }
        wl_array_release(&keys);
    }

    void keyboardRestore(const SSeats& s) {
        const auto surf = g_pSeatManager->m_state.keyboardFocus.lock();
        if (!surf)
            return;
        wl_array keys;
        wl_array_init(&keys);
        for (const auto code : g_pInputManager->getKeysFromAllKBs()) {
            if (auto* slot = static_cast<uint32_t*>(wl_array_add(&keys, sizeof(uint32_t))))
                *slot = code;
        }
        uint32_t depressed, latched, locked, group;
        userModifiers(depressed, latched, locked, group);
        for (const auto& k : s.keyboards) {
            k->sendLeave();
            k->sendEnter(surf, &keys);
            k->sendMods(depressed, latched, locked, group);
        }
        wl_array_release(&keys);
    }

    // ── дії ─────────────────────────────────────────────────────────────────

    std::string act(const std::string& kind, const Vector2D& pos, uint32_t button, int count) {
        g_pos   = pos;
        g_acted = Clock::now();

        SHit        h;
        std::string why;
        if (!hit(pos, h, why))
            return kind == "move" ? "ok" : why;

        const auto client = h.surface->client();
        const bool shared = userPointerIn(client);
        const bool sharedKb = userKeyboardIn(client);
        if ((shared || sharedKb) && g_pInputManager->hasHeldButtons())
            return "busy";

        const auto seats = seatsOf(client);
        if (seats.pointers.empty())
            return "nopointer";

        h.window->setSuspended(false);
        pointerEnter(seats, h.surface, h.local);

        if (kind == "click") {
            g_clickPid   = h.window->backend().pid();
            g_clickUntil = Clock::now() + std::chrono::seconds(8);
            g_kbWin      = h.window;
            g_ws->rememberFocusedWindow(h.window);
            if (h.window->isFloating())
                Desktop::windowState()->raise(h.window);
            if (const auto main = h.window->wlSurface()->resource())
                keyboardEnter(seats, main);

            for (int i = 0; i < count; i++) {
                for (const auto& p : seats.pointers) {
                    p->sendButton(nowMs(), button, WL_POINTER_BUTTON_STATE_PRESSED);
                    p->sendFrame();
                    p->sendButton(nowMs(), button, WL_POINTER_BUTTON_STATE_RELEASED);
                    p->sendFrame();
                }
            }
            if (sharedKb)
                keyboardRestore(seats);
        } else if (kind == "scroll") {
            const int notches = count; // >0 — донизу
            for (const auto& p : seats.pointers) {
                p->sendAxisSource(WL_POINTER_AXIS_SOURCE_WHEEL);
                p->sendAxisValue120(WL_POINTER_AXIS_VERTICAL_SCROLL, 120 * notches);
                p->sendAxisDiscrete(WL_POINTER_AXIS_VERTICAL_SCROLL, notches);
                p->sendAxis(nowMs(), WL_POINTER_AXIS_VERTICAL_SCROLL, 15.0 * notches);
                p->sendFrame();
            }
        }

        if (shared)
            pointerRestore(seats);
        return "ok";
    }

    // Файл: перший рядок — шлях до розкладки XKB з потрібними символами, далі «моди клавіша».
    std::string keys(const std::string& path) {
        std::ifstream in(path);
        std::string   keymapPath, line;
        if (!std::getline(in, keymapPath))
            return "badfile";
        std::vector<std::pair<uint32_t, uint32_t>> strokes;
        while (std::getline(in, line)) {
            std::istringstream ls(line);
            uint32_t           mods = 0, code = 0;
            if (ls >> mods >> code)
                strokes.emplace_back(mods, code);
        }
        if (strokes.size() > 64)
            return "toolong";

        const auto w = keyboardWindow();
        if (!w)
            return "nowindow";
        if (w->backend().isX11())
            return "x11";
        const auto surf = w->wlSurface()->resource();
        if (!surf || !surf->client())
            return "nowindow";

        const auto client   = surf->client();
        const bool sharedKb = userKeyboardIn(client);
        if (sharedKb && g_pInputManager->hasHeldButtons())
            return "busy";
        const auto seats = seatsOf(client);
        if (seats.keyboards.empty())
            return "nokeyboard";

        const int fd = open(keymapPath.c_str(), O_RDONLY | O_CLOEXEC);
        struct stat st{};
        if (fd < 0 || fstat(fd, &st) || st.st_size <= 0) {
            if (fd >= 0)
                close(fd);
            return "badfile";
        }

        g_acted = Clock::now();
        g_kbWin = w;
        w->setSuspended(false);
        g_clickPid   = w->backend().pid();
        g_clickUntil = Clock::now() + std::chrono::seconds(8);

        keyboardEnter(seats, surf);
        for (auto* r : seats.rawKeyboards) {
            wl_keyboard_send_keymap(r, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, st.st_size);
        }
        close(fd); // libwayland уже зробила свою копію

        for (const auto& [mods, code] : strokes) {
            for (const auto& k : seats.keyboards) {
                k->sendMods(mods, 0, 0, 0);
                k->sendKey(nowMs(), code, WL_KEYBOARD_KEY_STATE_PRESSED);
                k->sendKey(nowMs(), code, WL_KEYBOARD_KEY_STATE_RELEASED);
                k->sendMods(0, 0, 0, 0);
            }
        }

        // розкладку людини назад
        if (const auto kb = g_pSeatManager->m_keyboard.lock()) {
            for (auto* r : seats.rawKeyboards) {
                wl_keyboard_send_keymap(r, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, kb->m_xkbKeymapV1FD.get(), kb->m_xkbKeymapV1String.length() + 1);
            }
        }
        if (sharedKb)
            keyboardRestore(seats);
        return "ok";
    }

    // ── нові вікна ──────────────────────────────────────────────────────────

    pid_t parentOf(pid_t pid) {
        std::ifstream in("/proc/" + std::to_string(pid) + "/stat");
        std::string   all;
        std::getline(in, all);
        const auto end = all.rfind(')');
        if (end == std::string::npos)
            return 0;
        std::istringstream rest(all.substr(end + 1));
        char               state = 0;
        pid_t              ppid  = 0;
        rest >> state >> ppid;
        return ppid;
    }

    bool descends(pid_t pid, pid_t ancestor) {
        for (int i = 0; i < 12 && pid > 1; i++, pid = parentOf(pid)) {
            if (pid == ancestor)
                return true;
        }
        return false;
    }

    // програму запустила команда ШІ: позначка в оточенні переживає й «kitty &», коли батька вже немає.
    // Лише хвилину: програма з трею, відкрита людиною пізніше, лишається в неї
    bool marked(pid_t pid) {
        std::ifstream in("/proc/" + std::to_string(pid) + "/environ");
        std::string   entry;
        while (std::getline(in, entry, '\0')) {
            if (!entry.starts_with("DRIFTAI_DESK="))
                continue;
            const auto age = std::time(nullptr) - std::atoll(entry.c_str() + 13);
            return age >= 0 && age < 60;
        }
        return false;
    }

    bool belongsToDesk(const PHLWINDOW& w) {
        const auto now = Clock::now();
        const auto pid = w->backend().pid();
        if (marked(pid))
            return true;
        if (now < g_expectUntil && !g_expectClass.empty() && lower(w->metadata().appID()).find(g_expectClass) != std::string::npos)
            return true;
        if (now < g_clickUntil && g_clickPid > 1 && descends(pid, g_clickPid))
            return true;
        // програма, що вся живе на столі ШІ (її діалоги й нові вікна)
        bool here = false, elsewhere = false;
        for (const auto& o : Desktop::viewState()->windows()) {
            if (o == w || !o->mapped() || o->backend().pid() != pid)
                continue;
            (o->m_workspace == g_ws ? here : elsewhere) = true;
        }
        return here && !elsewhere;
    }

    void onOpen(PHLWINDOW w) {
        if (!g_ws || !w || !belongsToDesk(w))
            return;
        const auto mon = g_ws->m_monitor.lock();
        if (!mon)
            return;
        w->m_workspace = g_ws;
        w->m_monitor   = mon;
        w->m_state |= Desktop::View::WINDOW_STATE_NO_INITIAL_FOCUS; // фокус людини лишається в неї
        g_expectUntil = {};
    }

    // ── хуки: щоб стіл ШІ не забирав фокус у людини ─────────────────────────

    PHLWINDOW popupOwner(const SP<CXDGPopupResource>& popup) {
        if (!popup)
            return nullptr;
        auto parent = popup->m_parent.lock();
        for (int i = 0; parent && i < 16; i++) {
            const auto p = parent->m_popup.lock();
            if (!p)
                break;
            parent = p->m_parent.lock();
        }
        if (!parent)
            return nullptr;
        const auto root = parent->m_surface.lock();
        for (const auto& w : Desktop::viewState()->windows()) {
            if (w->mapped() && w->wlSurface() && w->wlSurface()->resource() == root)
                return w;
        }
        return nullptr;
    }

    bool quiet(const PHLWINDOW& w) {
        return onDesk(w) && (!g_ws->visible() || recently(std::chrono::seconds(3)));
    }

    void grabHooked(void* self, SP<CXDGPopupResource> popup) {
        if (quiet(popupOwner(popup)))
            return; // меню відкриється, але не захопить мишу й клавіатуру людини
        reinterpret_cast<TGrab>(g_grabHook->m_original)(self, popup);
    }

    void activateHooked(CWindow* self, bool force) {
        if (onDesk(self->m_self.lock()) && !g_ws->visible())
            return;
        reinterpret_cast<TActivate>(g_activateHook->m_original)(self, force);
    }

    CFunctionHook* hook(const std::string& name, const std::string& demangled, const void* to) {
        for (const auto& f : HyprlandAPI::findFunctionsByName(g_handle, name)) {
            if (f.demangled.find(demangled) == std::string::npos)
                continue;
            auto* h = HyprlandAPI::createFunctionHook(g_handle, f.address, to);
            if (h && h->hook())
                return h;
        }
        return nullptr;
    }

    // ── кадри прихованого столу ─────────────────────────────────────────────

    // Hyprland не кличе малювати те, чого не видно; без цього програми на столі ШІ «замерзають».
    void frames(SP<CEventLoopTimer> self, void*) {
        std::chrono::milliseconds next(500);
        const bool watched = Clock::now() < g_watchUntil;
        if (g_ws && !g_ws->visible()) {
            if (const auto mon = g_ws->m_monitor.lock()) {
                for (const auto& w : Desktop::viewState()->windows()) {
                    if (onDesk(w))
                        w->setSuspended(false);
                }
                g_pHyprRenderer->sendFrameEventsToWorkspace(mon, g_ws, Time::steadyNow());
                if (watched)
                    next = std::chrono::milliseconds(16);
                else if (recently(std::chrono::seconds(15)))
                    next = std::chrono::milliseconds(33);
            }
        }
        self->updateTimeout(next);
    }

    // ── команди ─────────────────────────────────────────────────────────────

    std::string stop() {
        g_ws.reset();
        g_kbWin.reset();
        g_clickUntil = g_expectUntil = {};
        return "ok";
    }

    std::string start(const std::string& name) {
        const auto target = State::Workspace::resolver()->getWorkspaceTargetFromString(name);
        if (!target.valid())
            return "badworkspace";
        auto ws = State::Workspace::state()->find(target);
        if (!ws) {
            const auto mon = Desktop::focusState()->monitor();
            if (!mon)
                return "nomonitor";
            ws = State::Workspace::state()->create(target, mon, true);
            if (!ws)
                return "badworkspace";
            ws->ready();
        }
        const auto mon = ws->m_monitor.lock();
        if (!mon)
            return "nomonitor";
        if (ws != g_ws) {
            stop();
            g_ws  = ws;
            g_pos = mon->m_position + mon->m_size / 2.0;
        }
        return "ok";
    }

    std::string status() {
        if (!g_ws)
            return "{\"ws\":null}";
        const auto w   = keyboardWindow();
        const auto mon = g_ws->m_monitor.lock();
        return std::format("{{\"ws\":\"{}\",\"monitor\":\"{}\",\"visible\":{},\"x\":{},\"y\":{},\"window\":\"{}\"}}", g_ws->addressableName(), mon ? mon->m_name : "",
                           g_ws->visible() ? "true" : "false", static_cast<int>(g_pos.x), static_cast<int>(g_pos.y),
                           w ? std::format("0x{:x}", reinterpret_cast<uintptr_t>(w.get())) : "");
    }

    std::string command(const std::string& request) {
        std::istringstream in(request);
        std::string        name, cmd;
        in >> name >> cmd;

        if (cmd == "status") {
            std::string how;
            in >> how;
            // «status watch» шле віконце з видом на стіл: поки питає, кадри йдуть із повною частотою
            if (how == "watch") {
                const bool idle = Clock::now() >= g_watchUntil;
                g_watchUntil    = Clock::now() + std::chrono::seconds(1);
                if (idle && g_frames)
                    g_frames->updateTimeout(std::chrono::milliseconds(16));
            }
            return status();
        }
        if (cmd == "stop")
            return stop();
        if (cmd == "start") {
            std::string ws;
            in >> ws;
            return start(ws);
        }
        if (!g_ws)
            return "off";

        if (cmd == "move" || cmd == "click" || cmd == "scroll") {
            double x = 0, y = 0;
            if (!(in >> x >> y))
                return "usage";
            uint32_t button = BTN_LEFT;
            int      count  = 1;
            if (cmd == "click") {
                std::string b;
                in >> b >> count;
                button = b == "right" ? BTN_RIGHT : b == "middle" ? BTN_MIDDLE : BTN_LEFT;
                count  = std::clamp(count, 1, 3);
            } else if (cmd == "scroll") {
                in >> count;
                count = std::clamp(count, -30, 30);
            }
            return act(cmd, {x, y}, button, count);
        }
        if (cmd == "keys") {
            std::string path;
            std::getline(in >> std::ws, path);
            return keys(path);
        }
        if (cmd == "expect") {
            int seconds = 0;
            in >> seconds;
            std::string cls;
            in >> cls;
            g_expectClass = lower(cls);
            g_expectUntil = Clock::now() + std::chrono::seconds(std::clamp(seconds, 0, 60));
            return "ok";
        }
        if (cmd == "focus" || cmd == "step") {
            std::string address, direction;
            in >> address >> direction;
            for (const auto& w : Desktop::viewState()->windows()) {
                if (!onDesk(w) || std::format("0x{:x}", reinterpret_cast<uintptr_t>(w.get())) != address)
                    continue;
                if (cmd == "step") {
                    // звичайний диспетчер переносить слідом курсор людини, тому рухаємо вікно в розкладці самі
                    if (Fullscreen::controller()->isFullscreen(w) || (direction != "l" && direction != "r" && direction != "u" && direction != "d"))
                        return "usage";
                    g_layoutManager->moveInDirection(w->layoutTarget(), direction);
                    return "ok";
                }
                g_kbWin = w;
                g_ws->rememberFocusedWindow(w);
                if (w->isFloating())
                    Desktop::windowState()->raise(w);
                return "ok";
            }
            return "nowindow";
        }
        return "usage";
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    g_handle = handle;
    if (std::string(__hyprland_api_get_hash()) != __hyprland_api_get_client_hash())
        throw std::runtime_error("driftai: зібрано для іншої версії Hyprland");

    g_grabHook     = hook("addOrStartGrab", "CXDGShellProtocol::addOrStartGrab", reinterpret_cast<const void*>(&grabHooked));
    g_activateHook = hook("activate", "Desktop::View::CWindow::activate", reinterpret_cast<const void*>(&activateHooked));
    if (!g_grabHook || !g_activateHook)
        throw std::runtime_error("driftai: не вдалося перехопити потрібні функції Hyprland");

    g_open   = Event::bus()->m_events.window.openEarly.listen([](PHLWINDOW w) { onOpen(w); });
    g_frames = makeShared<CEventLoopTimer>(std::chrono::milliseconds(500), frames, nullptr);
    g_pEventLoopManager->addTimer(g_frames);

    HyprlandAPI::registerHyprCtlCommand(handle,
                                        IPC::Socket1::SCommand{.name    = "driftai",
                                                               .match   = IPC::Socket1::COMMAND_MATCH_PREFIX,
                                                               .handler = [](const IPC::Socket1::SRequest& r) { return IPC::Socket1::SResponse{command(r.command)}; }});

    return {"driftai", "Свій курсор і клавіатура для ШІ на окремому воркспейсі", "driftline", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    stop();
    g_open.reset();
    if (g_frames)
        g_pEventLoopManager->removeTimer(g_frames);
    g_frames.reset();
}
