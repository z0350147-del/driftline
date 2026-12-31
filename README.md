# Driftline

A desktop shell for [Hyprland](https://hypr.land), built with [Quickshell](https://quickshell.org). A dynamic island, a dock, desktop widgets, a lock screen, a launcher and settings, all animated.

[Українською](README.uk.md) · [Discord](https://discord.gg/mARAFPwsgU) · [Telegram](https://t.me/driftline_hyprland)

**Website:** https://z0350147-del.github.io/driftline/

![Driftline desktop](docs/desk.jpg)

> Speaks English, Ukrainian, Polish, German and Spanish. Better translations are welcome: they live in [`lang/`](lang).

## What is inside

- **Island** at the top: workspaces, clock, weather, music. It opens into quick settings, calendar, weather, notifications and power.
- **Widgets**: 111 looks for clocks, players, lyrics, system meters, weather, notes, a focus timer, the Moon and more, plus 11 ready-made desktops and 12 lock screens. Drag them, resize them, put them on the desktop or the lock screen. Right-click the desktop for a quick menu.
- **Lock screen editor**: move, resize, recolour or hide any part of it, on both the first screen and the password screen.
- **Light under load**: when a game or a render keeps the computer busy, moving widgets freeze and give the power back.
- **Any screen, any number of them**: smaller on a laptop, normal on a big monitor. Every monitor gets its own island, dock and widgets, and the menu opens where you are.
- **Capture** on `Print`: area, window or screen, photo or video, drawing, text recognition.
- **Music**: equalizer, synced lyrics, visualizers.
- **94 themes**, or colours taken from your wallpaper. Animated wallpaper changes.
- **Sounds** for menus, switches, captures and the lock screen. Quiet, and easy to turn off.
- **Privacy**: a dot in the island shows what is using your microphone, camera or screen.
- **Auto theme**: light by day, dark after sunset.
- **Calendar** from Google (read-only) or CalDAV: iCloud, Nextcloud, Fastmail.
- **VPN**: WireGuard and OpenVPN (needs `networkmanager-openvpn`) next to Wi-Fi.
- **AI chat** in the main menu: OpenAI, Claude or Gemini with your own key, or Ollama on your computer. The key stays in a file only you can read, and it can also look at your screen, run commands and work with files. It shows what it wants to do and waits for **Allow**; **Don’t ask again** covers that kind of action in that chat only. Changed and deleted files can be put back with one button; commands can’t. It can also click and type (needs `ydotool` with its `ydotoold` service, and `wtype`), shown by its own drawn pointer with a **Stop AI** button; your pointer jumps to the spot for a moment. **Autopilot**, off after every restart, stops asking about the screen, the mouse, the keyboard, the files the AI made itself, and opening known apps and sites. Commands, downloads, other files and critical actions still ask. The chat can also change the shell’s own settings (“change the language”, “use a light theme”). It asks every time for anything touching auto-update, lock and sleep, privacy, the microphone in recordings, notification history or the AI tab. Scripts get the same API: `qs -p ~/.config/driftline ipc call config describe`, plus `check` and `apply <key> <value>`.
- **AI side tab**: grab the little drop on the left edge above the middle of the screen and drag it (a click works too). The drop is the edge of the AI chat window itself, so you pull the window out like jelly. It stays open while you work elsewhere. Close it with the ✕ in its corner, by dragging its right edge back to the left, or with Esc. Don't want the drop? Turn on “Hide side grip” inside that window; bring it back in Settings (Win + ,) → Main menu → “AI side grip”.
- **Add-ons** page in the settings: turn the AI chat and the terminal look on or off.
- **Emoji** with search in five languages. If the Apple Color Emoji font is installed they look like on iPhone; it is not included here.
- **Also**: notes, dock, launcher, clipboard history, lock screen, polkit prompt, tray, volume display.

| | |
|---|---|
| ![Quick settings](docs/menu.jpg) | ![Weather](docs/weather.jpg) |
| Quick settings | Weather |
| ![Equalizer](docs/music.jpg) | ![Themes](docs/themes.jpg) |
| Equalizer | Themes |
| ![Widget editor](docs/editor.jpg) | ![Capture](docs/capture.jpg) |
| Widget editor | Capture |

## Install

Made and tested on Arch Linux with Hyprland 0.57 and Quickshell 0.3.2. It adapts to small laptop screens and several monitors. Hyprland must use the **Lua** config (`hyprland.lua`).

The easy way: a menu that installs the packages, downloads Driftline and adds it to Hyprland. It shows what it will do, and you can pick the language, main monitor, size, window keys and whether to take the Driftline terminal too.

```sh
curl -fsSL https://raw.githubusercontent.com/z0350147-del/driftline/main/install.sh | bash
```

By hand:

```sh
sudo pacman -S --needed quickshell hyprland cava grim slurp wl-clipboard cliphist \
  imagemagick ffmpeg gpu-screen-recorder satty tesseract tesseract-data-eng tesseract-data-ukr \
  matugen hyprsunset ddcutil wlopm networkmanager libnotify pipewire pipewire-audio wireplumber \
  python python-dateutil curl xdg-utils xdg-user-dirs git upower bluez pacman-contrib \
  gsettings-desktop-schemas adwaita-icon-theme qt6-imageformats noto-fonts noto-fonts-emoji kitty thunar
git clone https://github.com/z0350147-del/driftline ~/.config/driftline
ln -s ~/.config/driftline/driftline.lua ~/.config/hypr/driftline.lua
```

Add this line to the end of `~/.config/hypr/hyprland.lua`, then log in again:

```lua
require("driftline")
```

To try the shell first without touching your Hyprland config, run `qs -p ~/.config/driftline`. Key bindings will not work that way.

### Before you add it

- `driftline.lua` **replaces your bindings** on the keys below and on a few `SUPER + ALT` combinations. It also sets window animations, rounding and border colours, and starts the shell at login.
- Stop other bars and notification daemons (Waybar, Mako, Dunst), otherwise they will compete.
- Choosing a theme writes `~/.config/kitty/driftline.conf` and adds one `include` line to `kitty.conf`.

## Keys

| Keys | Action |
|---|---|
| `SUPER + D` or `SUPER + Space` | Launcher |
| `SUPER + Q` / `SUPER + E` / `SUPER + F` | Terminal / files / browser |
| `SUPER + C` | Close the window |
| `SUPER + arrows` | Go to the next window |
| `SUPER + 1…0` | Go to a workspace, with `SHIFT` move the window there |
| `SUPER + ALT + CTRL + F` | Maximize |
| `SUPER + ALT + Space` | Pause or play |
| `SUPER + ,` | Settings |
| `SUPER + .` | Emoji |
| `SUPER + SHIFT + C` | Colour picker |
| `SUPER + F1` | Guide |
| `SUPER + SHIFT + E` | Widget editor |
| `SUPER + W` | Wallpapers |
| `SUPER + SHIFT + M` | Music |
| `SUPER + SHIFT + V` | Clipboard |
| `Print` / `SHIFT + Print` | Photo / video |
| `SUPER + SHIFT + L` | Lock |
| `SUPER + Escape` | Power |

Full list: `SUPER + F1`. The Driftline ones can be changed in Settings, under Keys. A new install also sets the keys for windows, workspaces and apps; if you prefer your own, turn off **Driftline window keys** there. When you update from an older version, your keys stay as they are.

## Updating

When a new version is out, a notification appears. Hold its **Update** button, or hold the one in Settings, under **Updates**. That is all: the shell downloads the release, adds any programs the new version needs (it asks for your password in its own window), restarts and shows what is new. If the new version does not start, the previous one comes back.

You never need git or the installer for this. If you changed Driftline files yourself, your changes are kept. A copy downloaded as a ZIP updates the same way. If a program is missing, the same page offers to add it.

Automatic updates are off by default. When on, they wait until the screen is unlocked and no recording or fullscreen window is running.

## Network

New versions: the shell asks GitHub at startup and every hour. You can turn this off in Settings, under Updates.

Weather comes from [Open-Meteo](https://open-meteo.com) for the city set in Settings (at first it is guessed from your time zone, without the internet). Lyrics come from [LRCLIB](https://lrclib.net): the track title and artist are sent only while lyrics are on screen.

AI chat: nothing is sent until you add a key and write something. Then your messages go straight to the service you chose: OpenAI, Anthropic (Claude) or Google (Gemini). With Ollama they stay on your computer. Keys are in `~/.local/state/driftline/ai-keys.json`, readable only by you. For some Claude models, a refused question may be answered by another Claude model. Screenshots, files and command output go to the same service, but only after you allow it: each time, or once with “Don’t ask again”. In a folder you gave to a chat it reads without asking, except for files that look like keys or passwords. Copies for undo are in `~/.local/state/driftline/ai-undo`.

Calendars: if you connect one, the shell contacts only the address you gave, every 15 minutes. The address and app password are stored in a separate file only you can read, outside the project folder.

Your settings stay in `settings.json` and `widgets.json` next to the code. Git ignores both.

## Where things are

| Folder | What is there |
|---|---|
| `qml/` | the interface, one folder per part: island, menu, widgets, lock, wall, dock, settings, apps |
| `scripts/` | helpers for stats, wallpapers, colors, cursors, updates |
| `shaders/` | waves, water and transitions drawn by the GPU |
| `assets/` | fonts, sounds, emoji, cursors, color themes |
| `lang/` | translations |
| `term/` | kitty and fish look |

`shell.qml` starts everything, `driftline.lua` holds the keys.

## Uninstall

If you use the Driftline terminal, turn it off in Settings first. Then remove the `require("driftline")` line, `~/.config/hypr/driftline.lua` and `~/.config/driftline`. If you changed themes, also remove the `include driftline.conf` line from `kitty.conf`.

## License

[MIT](LICENSE)

The Bibata cursors are by [ful1e5](https://github.com/ful1e5/Bibata_Cursor) (GPL-3.0) and are downloaded from the author's page when you pick one; black is the default. Their preview pictures are in `cursors/bibata` under the same licence. The other cursors are drawn for Driftline.

The big widget lettering is set in [Unbounded](https://github.com/googlefonts/unbounded) (SIL Open Font License, see `assets/fonts/OFL.txt`).
