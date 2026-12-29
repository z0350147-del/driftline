# Driftline

Оболонка робочого столу для [Hyprland](https://hypr.land) на [Quickshell](https://quickshell.org). Острів, док, віджети, замок, лаунчер і налаштування, і все це плавно рухається.

[English](README.md) · [Дивитись відео](https://github.com/z0350147-del/driftline/releases/tag/v1.0.0) · [Discord](https://discord.gg/mARAFPwsgU) · [Telegram](https://t.me/driftline_hyprland)

![Демо Driftline](docs/demo.webp)

## Що всередині

- **Острів** угорі: столи, годинник, погода, музика. Розгортається у швидкі налаштування, календар, погоду, сповіщення й живлення.
- **Віджети**: 74 вигляди годинників, плеєрів, тексту пісень, датчиків, погоди й нотаток. Їх можна тягати, збільшувати, ставити на стіл або замок.
- **Знімки** на `Print`: область, вікно чи екран, фото або відео, малювання, розпізнавання тексту.
- **Музика**: еквалайзер, текст у такт, візуалізатори.
- **94 теми** або кольори зі шпалери. Анімована зміна шпалер.
- **А ще**: док, лаунчер, історія буфера, замок, вікно пароля, трей, показ гучності.

| | |
|---|---|
| ![Швидкі налаштування](docs/menu.jpg) | ![Погода](docs/weather.jpg) |
| Швидкі налаштування | Погода |
| ![Еквалайзер](docs/music.jpg) | ![Теми](docs/themes.jpg) |
| Еквалайзер | Теми |
| ![Редактор віджетів](docs/editor.jpg) | ![Знімок](docs/capture.jpg) |
| Редактор віджетів | Знімок |

## Встановлення

Зроблено й перевірено на Arch Linux з Hyprland 0.57 і Quickshell 0.3.2, на одному моніторі 1920×1080. На іншому не перевірялось. Hyprland має бути з **Lua**-конфігом (`hyprland.lua`).

```sh
sudo pacman -S --needed quickshell hyprland cava grim wl-clipboard cliphist \
  imagemagick ffmpeg gpu-screen-recorder satty tesseract tesseract-data-eng tesseract-data-ukr \
  matugen hyprsunset ddcutil wlopm networkmanager libnotify pipewire wireplumber python curl
git clone https://github.com/z0350147-del/driftline ~/.config/driftline
ln -s ~/.config/driftline/driftline.lua ~/.config/hypr/driftline.lua
```

Додай цей рядок у кінець `~/.config/hypr/hyprland.lua` і зайди в сеанс знову:

```lua
require("driftline")
```

Щоб спершу просто подивитись і не чіпати конфіг Hyprland, запусти `qs -p ~/.config/driftline`. Клавіші так не працюватимуть.

### Перед тим як додавати

- `driftline.lua` **замінює твої дії** на клавішах нижче і на кількох комбінаціях `SUPER + ALT`. Він також задає анімації вікон, заокруглення, колір рамок і запускає оболонку при вході.
- Вимкни інші панелі й сповіщення (Waybar, Mako, Dunst), бо вони заважатимуть одне одному.
- Вибір теми створює `~/.config/kitty/driftline.conf` і додає один рядок `include` у `kitty.conf`.

## Клавіші

| Клавіші | Дія |
|---|---|
| `SUPER + Space` | Лаунчер |
| `SUPER + ,` | Налаштування |
| `SUPER + F1` | Довідка |
| `SUPER + SHIFT + E` | Редактор віджетів |
| `SUPER + SHIFT + W` | Шпалери |
| `SUPER + SHIFT + M` | Музика |
| `SUPER + SHIFT + V` | Буфер обміну |
| `Print` / `SHIFT + Print` | Фото / відео |
| `SUPER + SHIFT + L` | Замок |
| `SUPER + Escape` | Живлення |

Усе можна змінити в налаштуваннях.

## Оновлення

Відкрий налаштування, пункт **Оновлення**. Там видно твою версію і що нового, а кнопка **Оновити** ставить останній випуск і перезапускає панель. Якщо нова версія не запуститься, повернеться попередня.

Автооновлення спершу вимкнене. Якщо ввімкнути, воно чекає, поки екран не заблоковано, запис не йде і немає вікна на весь екран.

Кнопка працює для копії з git, у якій ти не міняв код. Якщо в тебе 1.0, один раз виконай `git pull` у теці Driftline і перезапусти панель.

## Мережа

Нові версії: панель питає GitHub раз на 6 годин. Це можна вимкнути в налаштуваннях, пункт «Оновлення».

Погода йде з [Open-Meteo](https://open-meteo.com) для міста з налаштувань (типово Київ). Текст пісень береться з [LRCLIB](https://lrclib.net): назва й виконавець надсилаються лише тоді, коли текст показано на екрані.

Твої налаштування лежать у `settings.json` і `widgets.json` поруч із кодом. Git їх ігнорує.

## Видалення

Прибери рядок `require("driftline")`, файл `~/.config/hypr/driftline.lua` і теку `~/.config/driftline`. Якщо міняв теми, прибери ще рядок `include driftline.conf` з `kitty.conf`.

## Ліцензія

[MIT](LICENSE)
