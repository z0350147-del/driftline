# Driftline

A desktop shell for [Hyprland](https://hypr.land), [niri](https://github.com/YaLTeR/niri), [Sway](https://swaywm.org), [driftwm](https://github.com/malbiruk/driftwm) and a few more, built with [Quickshell](https://quickshell.org). A dynamic island, a dock, desktop widgets, a lock screen, a launcher and settings, all animated.

[Українською](README.uk.md) · [Discord](https://discord.gg/mARAFPwsgU) · [Telegram](https://t.me/driftline_hyprland)

**Website:** https://z0350147-del.github.io/driftline/

![Driftline desktop](docs/desk.jpg)

> Speaks English, Ukrainian, Polish, German and Spanish. Better translations are welcome: they live in [`lang/`](lang).

## What is inside

- **Island** at the top: workspaces, clock, weather, music. It opens into quick settings, calendar, weather, notifications and power.
- **Widgets**: 177 looks, including a set styled after iOS: clocks, players, lyrics, system meters, dot boards, weather, notes, a focus timer, a working terminal, a console for your own scripts, the Moon and more, plus 14 ready-made desktops and 12 lock screens. Drag them, resize them, put them on the desktop or the lock screen. Right-click the desktop for a quick menu.
- **Lock screen editor**: move, resize, recolour or hide any part of it, on both the first screen and the password screen.
- **New Year greeting**: it asks at 21:00 on 31 December, then counts down the last ten seconds, shatters the screen at midnight and sets a festive desktop with fireworks, snow and the Shchedryk carol. Keep it for an hour, for the day or as long as you like.
- **Community looks**: pick a desktop [on the website](https://z0350147-del.github.io/driftline/looks/) and press “Apply to my desktop”: colours, widgets, lock screen and wallpaper change in one click, and your own look comes back the same way. Sign in with GitHub on the page to publish your own look with tags and pictures, and to like the others.
- **Performance**: choose how much the shell moves: minimum, balanced or maximum.
- **Game mode**: it notices a game by itself, holds notifications until you finish and pauses animations. You choose when it turns on (any game, fullscreen only, anything fullscreen or a button), add apps it should treat as games, and pick what it does. It can show processor, graphics card and memory load over the game, with your own corner, size and transparency.
- **Light under load**: when a game or a render keeps the computer busy, moving widgets freeze and give the power back.
- **Any screen, any number of them**: smaller on a laptop, normal on a big monitor. Every monitor gets its own island, dock and widgets, and the menu opens where you are.
- **Capture** on `Print`: area, window or screen, photo or video, text recognition, and a built-in editor with arrows, text, highlighter, blur and crop.
- **Music**: equalizer, synced lyrics, visualizers.
- **94 themes**, or colours taken from your wallpaper. Animated wallpaper changes, an optional pack of 30 photos in 4K, and a web search for more right in the picker.
- **Sounds** for menus, switches, captures and the lock screen. Quiet, and easy to turn off.
- **Privacy**: a dot in the island shows what is using your microphone, camera or screen. While you share the screen the island says so and counts the time.
- **Auto theme**: light by day, dark after sunset.
- **Calendar** from Google (read-only) or CalDAV: iCloud, Nextcloud, Fastmail.
- **VPN**: WireGuard and OpenVPN (needs `networkmanager-openvpn`) next to Wi-Fi.
- **AI chat** in the main menu: OpenAI, Claude or Gemini with your own key, or Ollama on your computer. The key stays in a file only you can read, and it can also look at your screen, run commands and work with files. It shows what it wants to do and waits for **Allow**; **Don’t ask again** covers that kind of action in that chat only. Changed and deleted files can be put back with one button; commands can’t. The chat can also change the shell’s own settings (“change the language”, “use a light theme”). It asks every time for anything touching auto-update, lock and sleep, privacy, the microphone in recordings, notification history or the AI itself. Scripts get the same API: `qs -p ~/.config/driftline ipc call config describe`, plus `check` and `apply <key> <value>`.
- **Drifty, the AI with a voice**: press `SUPER + SHIFT + A` and just talk, you can interrupt it. It opens apps, clicks and types with its own pointer while yours stays free, and it asks before it acts. It can also listen for its name; that is off until you turn it on, and until it hears the name nothing leaves your computer.
- **AI chat on the side**: grab the little drop on the edge of the screen and pull, the chat window stretches out like jelly. It stays open while you work elsewhere. In Settings → AI pick where Drifty lives: in the island, on the side, both, or nowhere.
- **Add-ons** page in the settings: turn the AI chat, the terminal look and the login screen (an SDDM theme) on or off. The login screen has a Driftline splash, a light and a dark look, and a red power button you hold to sleep, restart or shut down. It is installed only if you ask for it.
- **Emoji** with search in five languages. If the Apple Color Emoji font is installed they look like on iPhone; it is not included here.
- **Also**: notes, dock, launcher, clipboard history, lock screen, polkit prompt, tray, volume display.

| | |
|---|---|
| ![AI chat on the side](docs/side.jpg) | ![Quick settings](docs/menu.jpg) |
| AI chat on the side | Quick settings |
| ![New Year greeting](docs/newyear.jpg) | ![Festive desktop](docs/festive.jpg) |
| New Year greeting | Festive desktop |
| ![Dot board desktop](docs/board.jpg) | ![Shapes desktop](docs/shapes.jpg) |
| Ready-made desktop: dot board | Ready-made desktop: shapes |
| ![Themes](docs/themes.jpg) | ![Widget editor](docs/editor.jpg) |
| Themes | Widget editor |
| ![Equalizer](docs/music.jpg) | ![Weather](docs/weather.jpg) |
| Equalizer | Weather |
| ![Notes](docs/notes.jpg) | ![Capture](docs/capture.jpg) |
| Notes | Capture |
| ![AI settings](docs/ai.jpg) | ![Guide](docs/guide.jpg) |
| AI settings | Guide |

## Install

Made on Arch Linux with Hyprland 0.57 and Quickshell 0.3.2. It adapts to small laptop screens and several monitors.

### Window managers

Driftline started on Hyprland and is not built on any other project. The installer finds the window manager you use, or lets you choose one.

| Window manager | What works |
| --- | --- |
| Hyprland 0.55 and newer, with the **Lua** config (`hyprland.lua`) | everything |
| niri 25.11 and newer | everything except blur behind the dock and pinning a window on top |
| Sway | everything except blur behind the dock |
| driftwm | everything except blur behind the dock and hiding the idle cursor. It has an endless canvas instead of workspaces, so the island shows your bookmarks. It also has no virtual pointer, so the AI can manage windows and type, but can't move the mouse |
| labwc, Wayfire | the shell, its keys, the window list and the lock screen. The AI can't switch workspaces there, and moving windows stays as in your own config |

Only Hyprland is in everyday use here. The others were checked in virtual sessions with a real panel, so please open an issue if something is off on a real screen. river, GNOME and KDE Plasma are not supported.

### Systems

| System | Packages |
| --- | --- |
| Arch, CachyOS, EndeavourOS, Manjaro and others based on Arch | from the system itself |
| Fedora 44 and newer | Hyprland and Quickshell come from the community COPR `lionheartp/Hyprland`, the installer adds it |
| openSUSE Tumbleweed | Quickshell comes from the community repository `home:AvengeMedia:danklinux`, the installer adds it |
| Ubuntu 26.10, Debian sid | from the system itself |
| NixOS 26.11 and unstable | a module for your configuration, [see below](#nixos) |
| Solus | from the system itself. It has no cliphist and hyprsunset, so no clipboard history and night light |
| Void | from the system itself, with niri, Sway, labwc or Wayfire. Void does not have Hyprland |

The installer was run in clean copies of Fedora 45, openSUSE Tumbleweed, Ubuntu 26.10, Debian sid, NixOS 26.11, Solus and Void. Everyday use is tested on Arch, so if something is off on another system, please open an issue. Ubuntu 26.04 and Linux Mint have neither a new enough Hyprland nor Quickshell, and Alpine has no Quickshell. On any other system install the programs yourself, and the menu will do the rest.

<a id="nixos"></a>
### NixOS

Programs on NixOS come from your configuration, so add the Driftline module first. It brings Hyprland (or what you set in `programs.driftline.windowManager`: `niri`, `sway` or `other`), Quickshell, the other programs, fonts and services. With flakes:

```nix
# flake.nix
inputs.driftline.url = "github:z0350147-del/driftline";
# in nixosSystem
modules = [ inputs.driftline.nixosModules.default { programs.driftline.enable = true; } ];
```

Without flakes:

```nix
# configuration.nix
imports = [ "${builtins.fetchTarball "https://github.com/z0350147-del/driftline/archive/main.tar.gz"}/nix/module.nix" ];
programs.driftline.enable = true;
```

Rebuild the system, then run the installer below. It puts the shell into `~/.config/driftline`, where it keeps your settings, and adds it to `hyprland.lua` or to the config of your window manager. If Home Manager owns that file, the installer shows the line to add yourself.

### Any system

The easy way: a menu that installs the packages, downloads Driftline and adds it to your window manager. It shows what it will do, and you can pick the language, main monitor, size, window keys and whether to take the Driftline terminal and the wallpaper pack too.

```sh
curl -fsSL https://raw.githubusercontent.com/z0350147-del/driftline/main/install.sh | bash
```

By hand, on Arch with Hyprland:

```sh
sudo pacman -S --needed quickshell hyprland cava grim slurp wl-clipboard cliphist \
  imagemagick ffmpeg gpu-screen-recorder tesseract tesseract-data-eng tesseract-data-ukr \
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

On another window manager replace `hyprland` and `hyprsunset` in that list with yours and `gammastep`. Instead of the link and the line, run one of these. `drop` instead of `setup` takes everything back out:

```sh
python3 ~/.config/driftline/scripts/wmkeys.py setup niri   # or sway, driftwm, labwc, wayfire
```

### Before you add it

- On Hyprland `driftline.lua` **replaces your bindings** on the keys below and on a few `SUPER + ALT` combinations. It also sets window animations, rounding and border colours, and starts the shell at login.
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

Community looks: the shell contacts the website only when you press “Apply to my desktop” there. It fetches that look and its wallpaper from GitHub, and nothing about you is sent. “Publish my look” opens the website with your look as a code: colours, widget places and the lock screen. Note texts, photos and file paths are left out. Every look is a public issue in this repository, so your GitHub name is shown next to it, and you can edit or close it at any time.

Community page: signing in is optional. It goes through a small Cloudflare worker that passes GitHub’s key to your browser and stores nothing; the key can only work with issues in the Driftline repository, and “Sign out” revokes it.

Wallpapers from the web: only when you search, your words go to Wallhaven, Wikimedia Commons and Wikidata, which translates them into English. No account or key is used. If your own DNS is slow to answer, the shell also asks 1.1.1.1 and 8.8.8.8 (encrypted) for the addresses of these sites and of the AI you connected.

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

If you use the Driftline terminal, turn it off in Settings first. Then remove the `require("driftline")` line and `~/.config/hypr/driftline.lua`, or on another window manager run `python3 ~/.config/driftline/scripts/wmkeys.py drop niri` (or `sway`, `driftwm`, `labwc`, `wayfire`). After that delete `~/.config/driftline` and `~/.local/share/applications/driftline-link.desktop` (it opens `driftline://` links from the website). If you changed themes, also remove the `include driftline.conf` line from `kitty.conf`.

## License

[MIT](LICENSE)

The Bibata cursors are by [ful1e5](https://github.com/ful1e5/Bibata_Cursor) (GPL-3.0) and are downloaded from the author's page when you pick one; black is the default. Their preview pictures are in `cursors/bibata` under the same licence. The other cursors are drawn for Driftline.

The photos in the wallpaper pack are CC0, and [walls/CREDITS.md](walls/CREDITS.md) says who took them. The New Year wallpaper is [a photo from Unsplash](https://unsplash.com/photos/brown-and-white-house-near-snow-covered-mountain-during-daytime-con0IJVoI5A) under the Unsplash License. The New Year greeting plays "Carol of the Bells" by the USAF Heritage of America Band (public domain), cut and mixed with sound effects.

The big widget lettering is set in [Unbounded](https://github.com/googlefonts/unbounded) (SIL Open Font License, see `assets/fonts/OFL.txt`).
