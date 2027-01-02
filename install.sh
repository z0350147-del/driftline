#!/usr/bin/env bash
# Установник Driftline: меню, пакети, завантаження й один рядок у конфігу менеджера вікон.
#   curl -fsSL https://raw.githubusercontent.com/z0350147-del/driftline/main/install.sh | bash
# --update: оновити встановлене без меню. --dry-run: показати все й нічого не змінити. --yes [--terminal] [--wallpapers] [--sddm] [--no-autostart]: без меню.
# Разом із --yes можна: --lang=uk --screen=DP-1 --others=all|bars|none --size=100 --own-keys --wm=hyprland|niri|sway|driftwm|labwc|wayfire
# Усе в main(): так bash дочитує файл до кінця, перш ніж щось робити

main() {
set -u
shopt -s checkwinsize
export LC_ALL=C.UTF-8 GIT_TERMINAL_PROMPT=0
SHELL_REPO=${DRIFTLINE_REPO:-https://github.com/z0350147-del/driftline}
SLACK_REPO=${DRIFTLINE_SLACK_REPO:-https://github.com/z0350147-del/driftline-slack}
# набір шпалер лежить у випуску, а не в коді: так його качає лише той, хто вибрав. Хто знімав: walls/CREDITS.md
WALLS_URL=${DRIFTLINE_WALLS:-https://github.com/z0350147-del/driftline/releases/download/v1.7.0/driftline-wallpapers.tar}
WALLS_SUM=c9ea75c9f5685fbeb6c8886cb4005fabc55fa8ba6206216596f570e4c606a3a3 WALLS_SIZE=41144320 WALLS_N=30
CONF=${XDG_CONFIG_HOME:-$HOME/.config}; HYPR=$CONF/hypr; LUA=$HYPR/hyprland.lua; LINK=$HYPR/driftline.lua
LOG=${XDG_STATE_HOME:-$HOME/.local/state}/driftline-install.log
SAMPLE=/usr/share/hypr/hyprland.lua
[ -f $SAMPLE ] || ! command -v Hyprland > /dev/null || SAMPLE=$(readlink -f "$(command -v Hyprland)" | sed 's|/bin/[^/]*$||')/share/hypr/hyprland.lua
PKGS="quickshell hyprland poppler cava grim slurp wl-clipboard cliphist imagemagick ffmpeg gpu-screen-recorder tesseract tesseract-data-eng matugen hyprsunset ddcutil wlopm networkmanager libnotify pipewire pipewire-audio wireplumber python python-dateutil curl git xdg-utils xdg-user-dirs upower bluez pacman-contrib gsettings-desktop-schemas adwaita-icon-theme qt6-imageformats"
# те, без чого голий Arch лишиться з мертвими клавішами або квадратиками замість літер
any() { local c; for c in "$@"; do command -v "$c" > /dev/null && return; done; return 1; }
any kitty foot ghostty alacritty wezterm konsole ptyxis gnome-terminal xfce4-terminal xterm || PKGS+=" kitty"
any driftline-slack dolphin nautilus thunar nemo pcmanfm-qt pcmanfm || [ -e "$HOME/.local/bin/driftline-slack" ] || PKGS+=" thunar"
[ -n "$(fc-list :lang=en family 2> /dev/null)" ] || PKGS+=" noto-fonts"
[ -n "$(fc-list :lang=und-zsye family 2> /dev/null)" ] || PKGS+=" noto-fonts-emoji"
case ${LANG:-} in uk*) PKGS+=" tesseract-data-ukr" ;; de*) PKGS+=" tesseract-data-deu" ;; es*) PKGS+=" tesseract-data-spa" ;; pl*) PKGS+=" tesseract-data-pol" ;; esac
TERM_PKGS="kitty fish starship fastfetch ttf-jetbrains-mono-nerd"
SLACK_PKGS="python-gobject libarchive udisks2 qt6-multimedia xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk"

# ── пакети в різних системах. Усі списки вище з назвами Arch, тут вони перекладаються на назви цієї системи ──
SKIPPED=${XDG_STATE_HOME:-$HOME/.local/state}/driftline-skipped   # чого в цій системі немає: вдруге не просимо
COPR=lionheartp/Hyprland OBS=home:/AvengeMedia:/danklinux
MIN_HYPR=0.55 MIN_QS=0.3 MIN_NIRI=25.11   # старіший niri не вміє підключати другий файл
fam=other os="this system" os_id= os_ver=
if [ -r "${DRIFT_OS:=/etc/os-release}" ]; then
    os_id=$(. "$DRIFT_OS"; echo "${ID:-}"); os_ver=$(. "$DRIFT_OS"; echo "${VERSION_ID:-}"); os=$(. "$DRIFT_OS"; echo "${PRETTY_NAME:-${NAME:-this system}}" | sed "s/ *(.*//")
    case " $os_id $(. "$DRIFT_OS"; echo "${ID_LIKE:-}") " in *" arch "*) fam=arch ;; *suse*) fam=suse ;; *" fedora "*) fam=fedora ;; *" debian "* | *" ubuntu "*) fam=debian ;; *" void "*) fam=void ;; *" solus "*) fam=solus ;; *" nixos "*) fam=nix ;; esac
fi
case $fam in suse) command -v zypper ;; fedora) command -v dnf ;; debian) command -v apt-get ;; void) command -v xbps-install ;; solus) command -v eopkg ;; nix) true ;; *) false ;; esac > /dev/null || { command -v pacman > /dev/null && fam=arch || fam=other; }
# системи-образи (Silverblue, Bazzite): програми там ставлять інакше, ніж звичайним dnf
[ ! -e /run/ostree-booted ] || fam=other
native() { # назви Arch -> назви цієї системи. Порожньо: окремого пакета тут немає або він не потрібен
    local p; for p in "$@"; do case $fam:$p in
        arch:* | other:* | nix:*) echo "$p" ;;
        void:hyprland | void:hyprsunset | void:xdg-desktop-portal-hyprland | solus:cliphist | solus:hyprsunset | solus:tesseract-data-*) ;;   # там їх немає
        void:quickshell) echo quickshell mesa-dri ;;      # без драйвера Mesa вікна не намалюються, а сам він не тягнеться
        void:poppler) echo poppler-utils ;; void:imagemagick) echo ImageMagick ;; void:ffmpeg) echo ffmpeg6 ;;
        void:tesseract) echo tesseract-ocr ;; void:tesseract-data-*) echo "tesseract-ocr-${p##*-}" ;;
        void:networkmanager) echo NetworkManager ;; solus:networkmanager) echo network-manager ;;
        void:pipewire-audio) echo alsa-pipewire libspa-bluetooth ;; solus:pipewire-audio) ;;
        void:wireplumber) echo wireplumber wireplumber-elogind elogind ;;
        solus:python-dateutil) echo python-dateutil ;; solus:python-gobject) echo python-gobject ;; solus:libarchive) echo libarchive-bin ;; solus:udisks2) echo udisks ;;
        void:thunar) echo Thunar ;; void:fish) echo fish-shell ;;
        void:noto-fonts | void:noto-symbols) echo noto-fonts-ttf ;; solus:noto-fonts | solus:noto-symbols) echo noto-sans-ttf ;; solus:noto-fonts-emoji) echo font-noto-emoji ;;
        void:noto-fonts-emoji | void:qt6-* | solus:qt6-*) echo "$p" ;;
        *:pacman-contrib | *:ttf-jetbrains-mono-nerd | fedora:starship) ;;
        debian:matugen) ;;
        fedora:poppler | debian:poppler) echo poppler-utils ;; suse:poppler) echo poppler-tools ;;
        fedora:imagemagick | suse:imagemagick) echo ImageMagick ;;
        fedora:ffmpeg) echo ffmpeg-free ;;
        debian:gpu-screen-recorder) echo gpu-screen-recorder-cli ;;
        suse:tesseract | debian:tesseract) echo tesseract-ocr ;;
        fedora:tesseract-data-*) echo "tesseract-langpack-${p##*-}" ;;
        debian:tesseract-data-*) echo "tesseract-ocr-${p##*-}" ;;
        suse:tesseract-data-*) case ${p##*-} in ukr) echo tesseract-ocr-traineddata-ukrainian ;; deu) echo tesseract-ocr-traineddata-german ;; spa) echo tesseract-ocr-traineddata-spanish ;; pol) echo tesseract-ocr-traineddata-polish ;; *) echo tesseract-ocr-traineddata-english ;; esac ;;
        fedora:networkmanager | suse:networkmanager) echo NetworkManager ;; debian:networkmanager) echo network-manager ;;
        suse:libnotify) echo libnotify-tools ;; debian:libnotify) echo libnotify-bin ;;
        debian:pipewire-audio) echo pipewire-pulse pipewire-alsa ;; *:pipewire-audio) echo pipewire-pulseaudio pipewire-alsa ;;
        *:python) echo python3 ;; suse:python-dateutil) echo python3-python-dateutil ;; *:python-dateutil) echo python3-dateutil ;;
        debian:python-gobject) echo python3-gi ;; *:python-gobject) echo python3-gobject ;;
        debian:libarchive) echo libarchive-tools ;; *:libarchive) echo bsdtar ;;
        fedora:qt6-imageformats) echo qt6-qtimageformats ;; debian:qt6-imageformats) echo qt6-image-formats-plugins ;;
        fedora:qt6-multimedia) echo qt6-qtmultimedia ;; suse:qt6-multimedia) echo qt6-multimedia-imports ;; debian:qt6-multimedia) echo qml6-module-qtmultimedia ;;
        fedora:qt6-declarative) echo qt6-qtdeclarative ;; suse:qt6-declarative) echo qt6-declarative-imports ;;
        debian:qt6-declarative) echo qml6-module-qtcore qml6-module-qtquick qml6-module-qtquick-effects qml6-module-qtquick-shapes qml6-module-qt-labs-folderlistmodel ;;
        fedora:thunar) echo Thunar ;;
        debian:noto-fonts) echo fonts-noto-core ;; *:noto-fonts) echo google-noto-sans-fonts ;;
        debian:noto-symbols) echo fonts-noto-core ;; fedora:noto-symbols) echo google-noto-sans-symbols-2-fonts ;; suse:noto-symbols) echo google-noto-sans-symbols2-fonts ;;
        debian:noto-fonts-emoji) echo fonts-noto-color-emoji ;; fedora:noto-fonts-emoji) echo google-noto-color-emoji-fonts ;; suse:noto-fonts-emoji) echo google-noto-coloremoji-fonts ;;
        debian:procps-ng | suse:procps-ng) echo procps ;;
        debian:polkit) echo pkexec polkitd ;; suse:polkit) echo polkit pkexec ;;
        *) echo "$p" ;;
    esac; done
}
stands() { # пакети з назвами цієї системи справді стоять
    case $fam in fedora | suse) rpm -q --whatprovides "$@" ;; debian) local p; for p in "$@"; do [ "$(dpkg-query -W -f '${db:Status-Status}' "$p")" = installed ] || return 1; done ;;
        void) local p; for p in "$@"; do xbps-query "$p" || return 1; done ;; solus) local p l; l=$(eopkg list-installed -N 2> /dev/null | awk '{ print $1 }'); for p in "$@"; do grep -qxF "$p" <<< "$l" || return 1; done ;; *) return 1 ;; esac > /dev/null 2>&1
}
older() { [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | head -1)" = "$1" ]; }   # перша версія старіша за другу
ver() { XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp} "$@" --version 2> /dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1; }
have() { # чи є те, що дає пакет Arch із такою назвою. Дивимось на саму програму: її могли поставити й інакше
    case $1 in
        niri) command -v niri && ! older "$(ver niri)" $MIN_NIRI ;;
        hyprland) command -v Hyprland && ! older "$(ver Hyprland)" $MIN_HYPR ;; quickshell) command -v qs && ! older "$(ver qs)" $MIN_QS ;;
        poppler) command -v pdftotext ;; wl-clipboard) command -v wl-copy ;; imagemagick) command -v magick ;; networkmanager) command -v nmcli ;; libnotify) command -v notify-send ;;
        pipewire-audio) command -v pipewire-pulse ;; wireplumber) command -v wpctl ;; bluez) command -v bluetoothctl ;; xdg-utils) command -v xdg-open ;; xdg-user-dirs) command -v xdg-user-dir ;;
        upower) command -v upower || stands upower ;; libarchive) command -v bsdtar ;; udisks2) command -v udisksctl ;; polkit) command -v pkexec ;; procps-ng) command -v pgrep ;;
        python) command -v python3 ;; python-dateutil) python3 -c 'import dateutil' ;; python-gobject) python3 -c 'import gi' ;;
        tesseract-data-*) tesseract --list-langs 2>&1 | grep -qx "${1##*-}" ;;
        gsettings-desktop-schemas) gsettings get org.gnome.desktop.interface icon-theme ;; adwaita-icon-theme) [ -f /usr/share/icons/Adwaita/index.theme ] || [ -f /run/current-system/sw/share/icons/Adwaita/index.theme ] ;;
        ttf-jetbrains-mono-nerd) fc-list | grep "JetBrainsMono Nerd Font" ;; noto-fonts) fc-list :lang=en family | grep . ;; noto-symbols) fc-list :charset=2715 family | grep -v Awesome ;; noto-fonts-emoji) fc-list :lang=und-zsye family | grep . ;;
        qt6-* | xdg-desktop-portal*) [[ $fam =~ ^(other|nix)$ ]] || stands $(native "$1") ;;
        *) command -v "$1" ;;
    esac > /dev/null 2>&1
}
lacks() { # назви Arch -> чого бракує, назвами цієї системи
    if [ $fam = arch ]; then pacman -T "$@" | xargs; return; fi
    local p n; for p in "$@"; do have "$p" || for n in $(native "$p"); do stands "$n" && ! [[ $p =~ ^(hyprland|quickshell|niri)$ ]] || grep -qsxF "$n" "$SKIPPED" || echo "$n"; done; done | awk '!seen[$0]++' | xargs
}
CORE="quickshell hyprland git python curl"
[ $fam = arch ] || PKGS+=" qt6-declarative polkit procps-ng noto-symbols"
where_from() { # звідки візьмуться Hyprland і Quickshell, якщо в самій системі їх немає
    case $fam in fedora) ls /etc/yum.repos.d/*copr*lionheartp*yprland* > /dev/null 2>&1 || echo "the $COPR repository from Fedora COPR" ;; suse) [ -f /etc/zypp/repos.d/driftline-extra.repo ] || echo "the $(sed 's|:/|:|g' <<< $OBS) repository from the openSUSE Build Service" ;; esac
}
hint() { # команда, якою ставлять ці пакети вручну
    local p; p=$(native "$@" | xargs); [ -n "$p" ] || return
    case $fam in arch) echo "sudo pacman -S $p" ;; fedora) echo "sudo dnf install $p" ;; suse) echo "sudo zypper install $p" ;; debian) echo "sudo apt install $p" ;; void) echo "sudo xbps-install -S $p" ;; solus) echo "sudo eopkg install $p" ;; nix) echo "add to environment.systemPackages: $p" ;; *) echo "$p" ;; esac
}
# те, що робиться від root. Один рядок для sudo в меню і для вікна пароля самої панелі
AS_ROOT='fam=$1 copr=$2 obs=$3; shift 3
case $fam in
    arch) pacman -S --needed --noconfirm "$@" || exit ;;
    fedora)
        case " $* " in *" hyprland "* | *" quickshell "*) ls /etc/yum.repos.d/*copr*lionheartp*yprland* > /dev/null 2>&1 || { dnf -y install "dnf5-command(copr)" && dnf -y copr enable "$copr" || exit; } ;; esac
        dnf -y install --skip-unavailable "$@" || exit
        case " $* " in *" hyprland "* | *" quickshell "*) for p in hyprland quickshell; do rpm -q $p > /dev/null 2>&1 && { dnf -y upgrade $p || exit; }; done; true ;; esac ;;
    suse)
        case " $* " in *" quickshell "* | *" matugen "*) [ -f /etc/zypp/repos.d/driftline-extra.repo ] || zypper -n addrepo -f -p 120 "$obs" driftline-extra || exit
            zypper -n --gpg-auto-import-keys refresh driftline-extra || exit ;; esac
        known=" $(zypper -q --no-refresh search -x "$@" 2> /dev/null | cut -d"|" -f2 | xargs) "
        for p in "$@"; do case "$known" in *" $p "*) set -- "$@" "$p" ;; *) zypper -q --no-refresh search -x --provides "$p" > /dev/null 2>&1 && set -- "$@" "$p" ;; esac; shift; done
        zypper -n install "$@"; c=$?; [ $c = 0 ] || [ $c -ge 100 ] && [ $c -lt 104 ] || exit $c ;;
    debian)
        export DEBIAN_FRONTEND=noninteractive; apt-get update || exit
        for p in "$@"; do apt-cache show "$p" > /dev/null 2>&1 && set -- "$@" "$p"; shift; done
        apt-get -y install "$@" || exit ;;
    void)
        xbps-install -S || exit
        for p in "$@"; do xbps-query -R "$p" > /dev/null 2>&1 && set -- "$@" "$p"; shift; done
        [ $# = 0 ] || xbps-install -y "$@" || exit
        for s in dbus elogind polkitd; do [ ! -d /etc/sv/$s ] || [ ! -d /var/service ] || [ -e /var/service/$s ] || ln -s /etc/sv/$s /var/service/; done
        # мережею може вже керувати інша служба: тоді не чіпаємо, щоб не обірвати інтернет
        case " $* " in *" NetworkManager "*) for s in dhcpcd wpa_supplicant iwd connmand; do [ ! -e /var/service/$s ] || busy=1; done; [ -n "${busy:-}" ] || [ ! -d /var/service ] || [ -e /var/service/NetworkManager ] || ln -s /etc/sv/NetworkManager /var/service/ ;; esac
        case " $* " in *" bluez "*) [ ! -d /var/service ] || [ -e /var/service/bluetoothd ] || ln -s /etc/sv/bluetoothd /var/service/ ;; esac; exit 0 ;;
    solus)
        eopkg -y update-repo || exit
        for p in "$@"; do eopkg info "$p" 2> /dev/null | grep -q "^Package file\|^Name" && set -- "$@" "$p"; shift; done
        [ $# = 0 ] || eopkg -y install "$@" || exit ;;
    *) exit 1 ;;
esac
# щойно поставлений Bluetooth сам не вмикається; без адаптера служба просто не запуститься
case " $* " in *" bluez "*) systemctl enable --now bluetooth.service ;; esac; exit 0'
as_root() { # чим стати root, пакети
    local by=$1; shift
    local at; [ "$os_id" = opensuse-slowroll ] && at=openSUSE_Slowroll || at=openSUSE_Tumbleweed
    $by sh -c "$AS_ROOT" sh $fam $COPR "https://download.opensuse.org/repositories/$OBS/$at/" "$@" || return
    [ $fam != arch ] || return 0
    local p; for p in "$@"; do stands "$p" || { mkdir -p "${SKIPPED%/*}"; grep -qsxF "$p" "$SKIPPED" || echo "$p" >> "$SKIPPED"; echo "not in this system: $p"; }; done
}
count() { # скільки оновлень чекає в системі
    case $fam in
        arch) command -v checkupdates > /dev/null && checkupdates | wc -l || echo '?' ;;
        fedora) local o; o=$(dnf -q -C check-upgrade 2> /dev/null); [ $? = 0 ] && echo 0 || { [ -n "$o" ] && grep -cE '^[^ ]+\.[^ ]+ +[^ ]+ +[^ ]+' <<< "$o" || echo '?'; } ;;
        suse) zypper -q --no-refresh lu 2> /dev/null | grep -c '^v ' ;;
        debian) apt list --upgradable 2> /dev/null | grep -c / ;;
        void) xbps-install -nuM 2> /dev/null | grep -c ' update ' ;;
        solus) eopkg list-upgrades -N 2> /dev/null | grep -c ' - ' ;;
        *) echo '?' ;;
    esac
}
has_pkg() { case $fam in debian) apt-cache show "$1" > /dev/null 2>&1 ;; suse) [ "$1" != quickshell ] || [[ $os_id =~ ^opensuse-(tumbleweed|slowroll)$ ]] ;; *) true ;; esac; }   # чи є пакет у сховищах цієї системи
no_wm() { # інші менеджери вікон: чого тут узагалі не дістати
    [ $WM != hyprland ] || return
    if [ $WM = driftwm ] && ! have driftwm; then echo "driftwm is not installed yet. Its page says how to get it: https://github.com/malbiruk/driftwm"
    elif ! have $WM && ! has_pkg $WM; then echo "$os has no $WMN package. Install $WMN yourself, then start again."
    elif ! have quickshell && ! has_pkg quickshell; then echo "$os has no Quickshell $MIN_QS, and Driftline is built with it. Ubuntu 26.10 and Debian sid have it. You can also build it yourself, then start again."; fi
}
too_old() { # пояснення, якщо тут узагалі не буде потрібного Hyprland
    [ $fam != arch ] && [ $WM = hyprland ] && ! have hyprland || return
    local v; v=$(ver Hyprland); [ -z "$v" ] || v="You have Hyprland $v, and "
    case $fam in
        debian) local c; c=$(apt-cache policy hyprland 2> /dev/null | sed -n 's/^ *Candidate: *\([0-9.]*\).*/\1/p')
            [ -n "$c" ] && ! older "$c" $MIN_HYPR || echo "Driftline needs Hyprland $MIN_HYPR or newer, and $os has ${c:-none}. Ubuntu 26.10 and Debian sid have it. If yours should too, run sudo apt update and start again." ;;
        suse) [[ $os_id =~ ^opensuse-(tumbleweed|slowroll)$ ]] || echo "Driftline needs Hyprland $MIN_HYPR or newer. On openSUSE it is in Tumbleweed and Slowroll, and this is $os." ;;
        void) echo "${v:-Void has no Hyprland of its own, and }Driftline needs Hyprland $MIN_HYPR or newer. Build it or add a repository you trust, then start again: everything else will be installed from here. Or choose niri or Sway below, Void has both." ;;
        nix) [ -z "$v" ] || echo "${v}Driftline needs $MIN_HYPR or newer. NixOS 26.11 and unstable have it." ;;
        other) [ -z "$v" ] || echo "${v}Driftline needs $MIN_HYPR or newer. Update it, then start again." ;;
    esac
}

# вибір на другому екрані; порожнє означає «вирішить сама оболонка»
pick_lang= pick_screen= pick_others=all pick_size=100 pick_keys=1 set_keys= pick_wm=
dry=0 yes=0 act=install want_term=0 want_slack=0 want_walls=0 want_door=0 want_auto=1 force_auto=
for a in "$@"; do case $a in
    --dry-run) dry=1 ;;
    --yes) yes=1 ;;
    --slack) want_slack=1 ;;
    --update) yes=1 act=update ;;
    --walls=*) act=walls yes=1 into=${a#*=} ;;   # лише набір шпалер у цю теку: просить scripts/addon.sh
    --missing) act=missing ;;
    --missing=slackwater) act=missing PKGS=$SLACK_PKGS ;;   # чого бракує: питає scripts/update.sh
    # питає сама оболонка: поставити ці пакети через вікно пароля; якою командою їх ставлять; скільки оновлень
    --get) shift; [ $# -gt 0 ] && as_root pkexec "$@"; exit ;;
    --hint) shift; hint "$@"; exit ;;
    --count) count; exit ;;
    --no-autostart) force_auto=0 ;;
    --terminal) want_term=1 ;;
    --no-terminal) want_term=0 ;;
    --wallpapers) want_walls=1 ;;
    --no-wallpapers) want_walls=0 ;;
    --sddm) want_door=1 ;;
    --lang=en | --lang=uk | --lang=de | --lang=es | --lang=pl) pick_lang=${a#*=} ;;
    --others=all | --others=bars | --others=none) pick_others=${a#*=} ;;
    --size=70 | --size=80 | --size=90 | --size=100 | --size=110 | --size=125 | --size=150) pick_size=${a#*=} ;;
    --screen=*) pick_screen=${a#*=}; [[ $pick_screen =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Unknown screen: $pick_screen"; exit 1; } ;;
    --own-keys) pick_keys=0 set_keys=1 ;;
    --wm=hyprland | --wm=niri | --wm=sway | --wm=driftwm | --wm=labwc | --wm=wayfire) pick_wm=${a#*=} ;;
    *) printf 'Usage: install.sh [--dry-run] [--yes [--terminal] [--wallpapers] [--sddm] [--no-autostart] [--lang=en|uk|de|es|pl] [--screen=NAME] [--others=all|bars|none] [--size=100] [--own-keys] [--wm=hyprland|niri|sway|driftwm|labwc|wayfire]] [--update]\n'; [ "$a" = --help ]; exit ;;
esac; done
[ "$(id -u)" != 0 ] || { echo "Run this as your normal user, not as root. It asks for your password when packages need it."; exit 1; }

# ── менеджер вікон: той, у якому людина зараз, інакше той, що стоїть. Hyprland, якщо нема жодного ──
BASE=$PKGS SLACK_BASE=$SLACK_PKGS
bin() { [ $1 = hyprland ] && echo Hyprland || echo $1; }
running() { local w; for w in hyprland niri sway driftwm labwc wayfire; do pgrep -u "$(id -u)" -x "\.?$(bin $w)(-wra.*)?" > /dev/null 2>&1 && { echo $w; return; }; done; }
use() { # менеджер вікон: від нього залежать пакети
    WM=$1; case $WM in hyprland) WMN=Hyprland ;; sway) WMN=Sway ;; wayfire) WMN=Wayfire ;; *) WMN=$WM ;; esac
    PKGS=$BASE SLACK_PKGS=$SLACK_BASE
    if [ $WM != hyprland ]; then
        PKGS=${BASE/ hyprland / $WM }; PKGS=${PKGS/ hyprsunset / gammastep }
        SLACK_PKGS=${SLACK_BASE/xdg-desktop-portal-hyprland/xdg-desktop-portal-$([ $WM = niri ] && echo gnome || echo wlr)}
        [ $WM != driftwm ] || PKGS=${PKGS/ driftwm / }      # в офіційних сховищах його нема, ставлять окремо
    fi
    CORE="quickshell $WM git python curl"
}
if [ -n "$pick_wm" ]; then WM=$pick_wm; else
    WM=$(running); for w in hyprland niri sway driftwm labwc wayfire; do [ -n "$WM" ] || ! command -v "$(bin $w)" > /dev/null || WM=$w; done
fi
use ${WM:-hyprland}
theirs() { case $1 in niri) echo "$CONF/niri/config.kdl" ;; sway) echo "$CONF/sway/config" ;; driftwm) echo "$CONF/driftwm/config.toml" ;; labwc) echo "$CONF/labwc/rc.xml" ;; wayfire) echo "$CONF/wayfire.ini" ;; *) echo "$LUA" ;; esac; }
choices() { local w; for w in hyprland niri sway driftwm labwc wayfire; do [[ $able = 1 && $w =~ ^(hyprland|niri|sway)$ ]] && has_pkg $w || command -v "$(bin $w)" > /dev/null || [ $w = $WM ] && echo $w; done; }
[ $act != missing ] || { [[ $fam =~ ^(other|nix)$ ]] || lacks $PKGS; exit 0; }
[ $yes = 1 ] || { exec 3<> /dev/tty; } 2> /dev/null || { echo "This menu needs a terminal. Without one, use --yes."; exit 1; }

# ── що вже є на цьому комп'ютері ──
look() {
    dir=$CONF/driftline had=0 blocked= linked=0 lua=yes
    local at; at=$(readlink -f "$LINK" 2> /dev/null)
    [ -n "$at" ] && [ -f "${at%/*}/shell.qml" ] && dir=${at%/*}
    if [ -f "$dir/shell.qml" ] && [ -f "$dir/driftline.lua" ]; then had=1
    elif [ -n "$(ls -A "$dir" 2> /dev/null)" ]; then blocked="${dir/#$HOME/\~} already has other files in it. Move them away, then start again."; fi
    if [ $WM != hyprland ]; then [ ! -f "$dir/scripts/wmkeys.py" ] || ! python3 "$dir/scripts/wmkeys.py" has $WM 2> /dev/null || linked=1
    else grep -qsE '^[^-]*require *\(? *["'\'']driftline["'\'']' "$LUA" && [ -e "$LINK" ] && linked=1; fi
    # стоїть Hyprland, який ще не розуміє Lua: наш рядок у конфігу він би просто не прочитав
    [ -z "$blocked" ] && [ $WM = hyprland ] && [ $fam = arch ] && command -v Hyprland > /dev/null && [ ! -f "$SAMPLE" ] && [ ! -f "$LUA" ] && blocked="Your Hyprland is too old for Driftline. Update the system with sudo pacman -Syu, then start again."
    [ -n "$blocked" ] || blocked=$(too_old)
    [ -n "$blocked" ] || blocked=$(no_wm)
    # свої клавіші вікон у чинному конфігу не чіпаємо, доки не попросять
    [ -n "$set_keys" ] || { [ $WM != hyprland ] && [ -s "$(theirs $WM)" ] && pick_keys=0 || pick_keys=1; }
    if [ ! -f "$LUA" ]; then lua=new; [ -f "$HYPR/hyprland.conf" ] && lua=conf; fi
    slack=$(dirname "$dir")/driftline-slack; has_slack=0; slack_blocked=0
    if [ -f "$slack/install.sh" ] && [ -f "$slack/Pane.qml" ]; then
        [ "$(readlink -f "$HOME/.local/bin/driftline-slack" 2> /dev/null)" = "$(readlink -f "$slack")/bin/driftline-slack" ] && has_slack=1
    elif [ -n "$(ls -A "$slack" 2> /dev/null)" ]; then slack_blocked=1; fi
    # Slackwater ще не вийшов: доки його нема на GitHub, меню про нього мовчить
    no_slack=0; [ $has_slack = 0 ] && [ -z "${DRIFTLINE_SLACK_REPO:-}" ] && [ ! -f "$slack/install.sh" ] && no_slack=1 want_slack=0
    has_term=0; [ $had = 1 ] && [ ! -f "$dir/scripts/term.sh" ] && want_term=0   # стара версія: спершу оновлення
    [ $had = 1 ] && [ -f "$dir/scripts/term.sh" ] && [ "$(bash "$dir/scripts/term.sh" status)" = on ] && has_term=1
    # шпалери кладемо туди, звідки їх бере панель
    walls=$([ $had = 1 ] && python3 -c 'import json, sys; print(json.load(open(sys.argv[1])).get("wallpaperDir") or "")' "$dir/settings.json" 2> /dev/null)
    walls=${walls:-$HOME/Pictures/Wallpapers}; has_walls=0; compgen -G "$walls/driftline-*.jpg" > /dev/null && has_walls=1
    # тема вікна входу: лише для SDDM із Qt 6, і лише якщо людина сама вибере
    has_door=0; [ -f /usr/share/sddm/themes/driftline/Main.qml ] && [ -f /etc/sddm.conf.d/zz-driftline.conf ] && has_door=1
    no_door=0; command -v sddm > /dev/null && command -v sddm-greeter-qt6 > /dev/null || no_door=1; [ $had = 0 ] || [ -f "$dir/scripts/sddm.sh" ] || no_door=2; [ $no_door = 0 ] || want_door=0
    # свій конфіг не міняємо без згоди: з hyprland.conf автозапуск спершу вимкнений
    [ $WM = hyprland ] || { lua=yes; [ ! -e "$(theirs $WM)" ] || [ -w "$(theirs $WM)" ] || lua=ro; }
    [ $lua = conf ] && want_auto=0
    [ -n "$force_auto" ] && want_auto=$force_auto
    also=
    # конфігом може керувати Home Manager: тоді файл лише для читання, і рядок людина додає сама
    [ $WM = hyprland ] && [ -f "$LUA" ] && [ ! -w "$LUA" ] && lua=ro
    if [[ ! $fam =~ ^(other|nix)$ ]]; then able=1; need_shell=$(lacks $PKGS); need_slack=$(lacks $SLACK_PKGS); need_term=$(lacks $TERM_PKGS)
    else able=0; need_shell=$(lacks $CORE); need_slack=; need_term=; also=$(for c in $PKGS; do [[ " $CORE pacman-contrib " == *" $c "* ]] || have "$c" || echo "$c"; done | xargs); fi
    # нові версії шукаємо у фоні: меню не чекає на інтернет
    [ "${1:-}" = again ] || { [ $had = 1 ] && news "$dir" shell; [ $has_slack = 1 ] && news "$slack" slack; }
    bars=; for c in waybar mako dunst swaync ags eww; do pgrep -xu "$(id -u)" $c > /dev/null && bars+="${bars:+, }$c"; done
}
OWN='github\.com[:/]z0350147-del/driftline(-slack)?(\.git)?/?$'
news() { # у файл пише: new, same, own (не наша копія), dirty, offline
    : > "$TMP/$2"; {
        local tip url; url=$(git -C "$1" config remote.origin.url)
        if [ "$(git -C "$1" rev-parse --show-toplevel 2> /dev/null)" != "$(readlink -f "$1")" ] || ! { [[ $url =~ $OWN ]] || [ "$url" = "$SHELL_REPO" ] || [ "$url" = "$SLACK_REPO" ]; }; then echo own
        elif [ -n "$(git -C "$1" status --porcelain -uno)" ]; then echo dirty
        else
            tip=$(timeout 20 git -C "$1" ls-remote origin refs/heads/main 2> /dev/null | cut -f1)
            if [ -z "$tip" ]; then echo offline; elif git -C "$1" merge-base --is-ancestor "$tip" HEAD 2> /dev/null; then echo same; else echo new; fi
        fi > "$TMP/$2.part"; mv "$TMP/$2.part" "$TMP/$2"; } 2> /dev/null &
}
is() { [ "$(cat "$TMP/$1" 2> /dev/null)" = "$2" ]; }
fresh() { { [ $had = 1 ] && is shell new; } || { [ $has_slack = 1 ] && is slack new; }; }
version() { cat "$dir/VERSION" 2> /dev/null; }
update_text() {
    local a= b=; [ $had = 1 ] && a=$(cat "$TMP/shell"); [ $has_slack = 1 ] && b=$(cat "$TMP/slack")
    if [ $had = 1 ] && [ -z "$a" ] || [ $has_slack = 1 ] && [ -z "$b" ]; then echo "Checking for a new version..."
    elif [ "$a" = new ] && [ "$b" = new ]; then echo "New versions of Driftline and Slackwater are out. Your settings stay."
    elif [ "$a" = new ]; then echo "A new version of Driftline is out. You have $(version). Your settings stay."
    elif [ "$b" = new ]; then echo "A new version of Slackwater is out."
    elif [ "$a$b" != "${a/offline/}$b" ] || [ "$b" = offline ]; then echo "Could not check for a new version. Is the internet on?"
    elif [ "$a" = dirty ] || [ "$b" = dirty ]; then echo "You changed the code yourself, so it can't be updated from here."
    elif [ "$a" = own ] || [ "$b" = own ]; then echo "This copy was not downloaded from GitHub, so it can't be updated from here."
    else echo "You have the latest version, $(version)."; fi
}
missing() { local m=$need_shell; { [ $want_slack = 1 ] || [ $has_slack = 1 ]; } && m+=" $need_slack"; [ $want_term = 1 ] && [ $has_term = 0 ] && [ $act = install ] && m+=" $need_term"; echo $m; }
todo() { [ $had = 0 ] || { [ $want_auto = 1 ] && [ $linked = 0 ]; } || { [ $want_slack = 1 ] && [ $has_slack = 0 ]; } || { [ $want_term = 1 ] && [ $has_term = 0 ]; } || { [ $want_walls = 1 ] && [ $has_walls = 0 ]; } || { [ $want_door = 1 ] && [ $has_door = 0 ]; } || [ -n "$(missing)" ]; }

# ── малювання ──
W=64
WORD=("      ██          ██    ▄█▀▀    ▄▄    ██  ██                    "
" ▄▄▄▄▄██  ▄▄ ▄▄▄  ▄▄  ▄▄██▄▄  ▄▄██▄▄  ██  ▄▄  ▄▄▄▄▄▄▄    ▄▄▄▄▄▄ "
"██    ██  ██▀▀    ██    ██      ██    ██  ██  ██    ██  ██    ██"
"██    ██  ██      ██    ██      ██    ██  ██  ██    ██  ██▀▀▀▀▀▀"
"▀█▄▄▄▄██  ██      ██    ██      ▀█▄▄  ██  ██  ██    ██  ▀█▄▄▄▄▄▄")
BAR=(" " ▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
B=$'\e[1m' D=$'\e[2m' N=$'\e[0m'
if [ "${TERM:-}" = linux ]; then A=$'\e[35m' OK=$'\e[32m' BAD=$'\e[31m'; tone() { C=$'\e[35m'; }
else A=$'\e[38;2;167;139;250m' OK=$'\e[38;2;61;168;110m' BAD=$'\e[38;2;226;92;84m'
    tone() { C=$'\e[38;2;'"$((167 - 109 * $1 / W));$((139 + 16 * $1 / W));$((250 - 26 * $1 / W))m"; }; fi
SIN=($(awk 'BEGIN { for (i = 0; i < 64; i++) printf "%d ", 100 * sin(i * 6.2831853 / 64) }'))
T=0 frame= paint=
put() { frame+="$PAD$1$N"$'\e[K\n'; }
head_() {
    local i x r h lo hi top= low=
    PAD=$(printf '%*s' $(( COLUMNS > W + 4 ? (COLUMNS - W) / 2 : 2 )) '')
    frame=$'\e[H\e[K\n'; for ((i = 0; i < (LINES - 34) / 3; i++)); do frame+=$'\e[K\n'; done
    if [ "$LINES" -ge 34 ] && [ "$COLUMNS" -ge $((W + 2)) ]; then
        if [ -z "$paint" ]; then for r in "${WORD[@]}"; do for ((x = 0; x < W; x += 4)); do tone $x; paint+=$C${r:x:4}; done; paint+=$'\n'; done; fi
        while IFS= read -r r; do put "$r"; done <<< "${paint%$'\n'}"
    else put "${B}driftline"; fi
    # вода під назвою. Поки ставимо, вона піднімається зліва направо: це і є поступ
    for ((x = 0; x < W; x++)); do
        ((x % 4)) || { tone $x; top+=$C; low+=$C; }
        if [ "$1" -lt 0 ]; then h=$(( 5 + (SIN[(x * 3 + T) & 63] * 3 + SIN[(x * 5 - T * 2) & 63] * 2) / 100 ))
        elif [ $((x * 100)) -lt $(($1 * W)) ]; then h=$(( 11 + (SIN[(x * 4 - T * 2) & 63] * 3 + SIN[(x * 7 + T) & 63]) / 100 )); else h=1; fi
        ((h < 1)) && h=1
        lo=$((h > 8 ? 8 : h)); hi=$((h > 8 ? h - 8 : 0)); top+=${BAR[hi]}; low+=${BAR[lo]}
    done
    put "$top"; put "$low"; put ""
    [ $dry = 1 ] && { put "${A}Dry run: nothing on this computer will change."; put ""; }
}
flush() { printf '%s\e[J' "$frame" >&3; T=$((T + 1)); }
wrap() { local l; while IFS= read -r l; do put "$2$l"; done < <(fold -sw $(((COLUMNS - 4 < W ? COLUMNS - 4 : W) - ${3:-0})) <<< "$1"); }
enter_ui() { printf '\e[?1049h\e[?25l\e[2J' >&3; ui=1; }
leave_ui() { [ "${ui:-0}" = 1 ] && printf '\e[?25h\e[?1049l' >&3; ui=0; }
size() { read -r LINES COLUMNS < <(stty size <&3 2> /dev/null); [ "${COLUMNS:-0}" -gt 0 ] || { LINES=24 COLUMNS=80; }; }
key() { # одна клавіша або порожньо, якщо за цей час нічого
    local k r; K=; IFS= read -rsn1 -t 0.06 k <&3; r=$?
    [ $r -gt 0 ] && { [ $r -gt 128 ] || quit; return; }
    case "$k" in "") K=enter ;; " ") K=space ;; $'\e') IFS= read -rsn2 -t 0.02 k <&3; case "$k" in '[A' | OA) K=up ;; '[B' | OB) K=down ;; '[C' | OC) K=right ;; '[D' | OD) K=left ;; "") K=esc ;; esac ;; *) K=$k ;; esac
}
quit() { leave_ui; [ -n "${1:-}" ] && printf '%s\n' "$1"; exit "${2:-0}"; }

# ── меню ──
ready() { [ $able = 1 ] || [ -z "$(missing)" ]; }
row() { # номер, стан (1, 0, done), назва, пояснення
    local mark="[ ]" at="  "; [ "$2" = 1 ] && mark="${A}[x]$N"; [ "$2" = done ] && mark="${OK} ✓ $N"
    [ $pos = $1 ] && at="$A> $N"
    put "$at$mark $B$3"
    # у низькому вікні все разом не влізе: там пояснюємо лише вибраний рядок
    [ "$LINES" -lt 49 ] && [ $pos != $1 ] || { wrap "$4" "      $D" 6; put ""; }
}
menu() {
    local pos=$((1 + no_slack)) list=0 m n rows moved=0 others
    enter_ui
    while :; do
        size; head_ -1
        m=$(missing); n=$(wc -w <<< "$m")
        if [ $had = 1 ]; then row 0 done "Driftline" "Already here: ${dir/#$HOME/\~}"
        else row 0 1 "Driftline" "The shell: island, dock, widgets, lock screen."; fi
        if [ $no_slack = 1 ]; then :; elif [ $has_slack = 1 ]; then row 1 done "Slackwater file manager" "Already here: ${slack/#$HOME/\~}"
        elif [ $slack_blocked = 1 ]; then row 1 0 "Slackwater file manager" "${slack/#$HOME/\~} already has other files in it."
        else row 1 $want_slack "Slackwater file manager" "Optional. Made for Driftline, in the same colours. Apps will use it too when you open or save a file."; fi
        if [ $has_term = 1 ]; then row 2 done "Driftline terminal" "The Driftline look is on."
        elif [ $had = 1 ] && [ ! -f "$dir/scripts/term.sh" ]; then row 2 0 "Driftline terminal" "Comes with the next version. Update first."
        else row 2 $want_term "Driftline terminal" "Optional. Kitty that opens fish, with a gliding cursor, theme colours and a short prompt. Your own configs stay, and you can turn it on or off later in Settings, Animations."; fi
        if [ $has_walls = 1 ]; then row 3 done "Wallpapers" "Already in ${walls/#$HOME/\~}"
        else row 3 $want_walls "Wallpapers" "Optional. $WALLS_N photos in 4K, $((WALLS_SIZE / 1000000)) MB: mountains, night sky, sea, deserts, cities. They go to ${walls/#$HOME/\~}, next to yours."; fi
        if [ $has_door = 1 ]; then row 4 done "Login screen" "The Driftline theme for SDDM is on."
        elif [ $no_door = 2 ]; then row 4 0 "Login screen" "Comes with the next version. Update first."
        elif [ $no_door = 1 ]; then row 4 0 "Login screen" "It is a theme for SDDM, and this computer has no SDDM with Qt 6."
        else row 4 $want_door "Login screen" "Optional. The Driftline look for SDDM: your wallpaper, colours and photo. Needs your password. Your current theme stays, and you can go back to it in Settings, Add-ons."; fi
        others=$(choices | wc -l); [ $others -gt 1 ] && others=" Left and right choose another window manager." || others=
        if [ $WM != hyprland ]; then
            if [ $linked = 1 ]; then row 5 done "Start with $WMN" "Already in your $WMN config.$others"
            elif [ $had = 1 ] && [ ! -f "$dir/scripts/wmkeys.py" ]; then row 5 0 "Start with $WMN" "Comes with the next version. Update first.$others"
            elif [ $lua = ro ]; then row 5 $want_auto "Start with $WMN" "Your $WMN config is read-only, so you will get a line to add to it yourself.$others"
            else row 5 $want_auto "Start with $WMN" "Adds Driftline and its keys to your $WMN config. They replace yours where they match. Your current file is copied first.$others"; fi
        elif [ $linked = 1 ]; then row 5 done "Start with Hyprland" "Already in hyprland.lua.$others"
        elif [ $lua = conf ]; then row 5 $want_auto "Start with Hyprland" "Creates hyprland.lua, and Hyprland will use it instead of your hyprland.conf. The old file stays, but its keys and rules stop working.$others"
        elif [ $lua = ro ]; then row 5 $want_auto "Start with Hyprland" "Your hyprland.lua is read-only, so add this line to it yourself: require(\"driftline\")"
        else row 5 $want_auto "Start with Hyprland" "Adds one line to hyprland.lua and sets the Driftline keys. They replace yours where they match. Your current file is copied first.$others"; fi
        rows=6; if [ $had = 1 ]; then rows=7
            fresh && [ $moved = 0 ] && { pos=6 moved=1; }
            local at="  " face="$D[ Update ]"; fresh && face="$A$B[ Update ]"; [ $pos = 6 ] && at="$A> $N"
            put "$at$face"; wrap "$(update_text)" "      $D" 6; put ""; fi
        if [ -n "$blocked" ]; then wrap "$blocked" "$BAD"
        elif [ $fam = nix ] && [ -n "$m" ]; then wrap "On NixOS programs come from your configuration. Add the Driftline module there, rebuild, and start this again: ${SHELL_REPO#https://}#nixos" "$BAD"
        elif [ $able = 0 ] && [ -n "$m" ]; then wrap "This menu can't install packages on $os. Install these yourself first: $m" "$BAD"
        elif [ $n -gt 0 ]; then
            put "$n $([ $n = 1 ] && echo package || echo packages) to install.$D P shows them."
            [ $list = 1 ] && wrap "$m" "$D"
            [[ " $m " != *" hyprland "* && " $m " != *" quickshell "* ]] || [ -z "$(where_from)" ] || wrap "They come from $os itself and $(where_from), which is made by the community and will be added." "$D"
        elif [ -n "$also" ]; then wrap "Some features need these programs too, install them when you like: $also" "$D"
        else put "All packages are already installed."; fi
        [ -n "$bars" ] && wrap "Running now: $bars. Turn it off later, or it will overlap with Driftline." "$A"
        put ""
        if fresh && [ $pos = 6 ]; then put "${D}Up and down move   Enter updates   Q quits"
        elif todo; then put "${D}Up and down move   Space chooses   Enter goes on   Q quits"; else put "${D}Everything is installed.   Q quits"; fi
        flush; key
        case $K in
            up | k) pos=$(((pos + rows - 1) % rows)) moved=1; [ $no_slack$pos = 11 ] && pos=0 ;;
            down | j) pos=$(((pos + 1) % rows)) moved=1; [ $no_slack$pos = 11 ] && pos=2 ;;
            space) case $pos in 1) [ $has_slack$slack_blocked = 00 ] && want_slack=$((1 - want_slack)) ;; 2) [ $has_term = 0 ] && { [ $had = 0 ] || [ -f "$dir/scripts/term.sh" ]; } && want_term=$((1 - want_term)) ;; 3) [ $has_walls = 0 ] && want_walls=$((1 - want_walls)) ;; 4) [ $has_door$no_door = 00 ] && want_door=$((1 - want_door)) ;; 5) [ $linked = 0 ] && want_auto=$((1 - want_auto)) ;; esac ;;
            left | right) [ $pos = 5 ] || continue; turn WM $([ $K = left ] && echo -1 || echo 1) $(choices); use $WM; want_auto=1; look again ;;
            p | P) list=$((1 - list)) ;;
            q | Q | esc) quit ;;
            u | U) fresh && ready && { act=update; return; } ;;
            enter) if [ $pos = 6 ]; then fresh && ready && { act=update; return; }; continue; fi
                act=install; [ -z "$blocked" ] && { [ $able = 1 ] || [ -z "$m" ]; } && todo && return ;;
        esac
    done
}

# ── другий екран: мова, монітори, розмір, клавіші ──
screens() { # «назва роздільність» кожного під'єднаного монітора; ядро зве їх так само, як Hyprland
    local d n m; for d in "${DRIFT_DRM:-/sys/class/drm}"/card*-*; do
        [ "$(cat "$d/status" 2> /dev/null)" = connected ] || continue
        n=${d##*/}; n=${n#*-}; m=; read -r m < "$d/modes" 2> /dev/null; echo "$n $m"
    done
}
option() { # номер, назва, значення, пояснення
    local at="  " l="$D " r="$D "; [ $pos = $1 ] && { at="$A> $N"; l="$A<"; r="$A>"; }
    put "$at$B$(printf '%-20s' "$2")$N$l$N $3 $r"; wrap "$4" "  $D" 2; put ""
}
turn() { # змінна, крок, значення…: наступне значення по колу
    local -n ref=$1; local n=$2 i; shift 2; local v=("$@")
    for i in "${!v[@]}"; do [ "${v[i]}" = "$ref" ] && { ref=${v[(i + n + ${#v[@]}) % ${#v[@]}]}; return; }; done; ref=${v[0]}
}
setup() { # 0: далі; 1: назад у меню
    local pos=0 mons=() names=("") m t n rows
    mapfile -t mons < <(screens); for m in "${mons[@]}"; do names+=("${m%% *}"); done
    [ -n "$pick_lang" ] || case ${LANG:-} in uk*) pick_lang=uk ;; de*) pick_lang=de ;; es*) pick_lang=es ;; pl*) pick_lang=pl ;; *) pick_lang=en ;; esac
    while :; do
        # з одним монітором питати про монітори нема чого
        rows=(lang size keys); [ ${#mons[@]} -gt 1 ] && rows=(lang screen others size keys)
        size; head_ -1; put "${B}A few choices"; put "${D}All of them can be changed later in Settings."; put ""
        for n in "${!rows[@]}"; do case ${rows[n]} in
            lang) case $pick_lang in uk) t="Українська" ;; de) t="Deutsch" ;; es) t="Español" ;; pl) t="Polski" ;; *) t="English" ;; esac
                option $n "Language" "$t" "For menus, settings and the guide." ;;
            screen) t="Automatic"; for m in "${mons[@]}"; do [ "${m%% *}" = "$pick_screen" ] && t="${m%% *}  $D${m#* }$N"; done
                [[ $pick_screen == eDP* ]] && t+=" ${D}built-in$N"
                option $n "Main monitor" "$t" "Widgets are edited here, and new notifications start here." ;;
            others) case $pick_others in bars) t="Island and dock" ;; none) t="Wallpaper only" ;; *) t="Everything" ;; esac
                option $n "Other monitors" "$t" "What Driftline shows on them." ;;
            size) t="$pick_size%"; [ $pick_size = 100 ] && t="Normal"
                option $n "Size" "$t" "Small screens already get a smaller island by themselves." ;;
            keys) t="Driftline keys"; [ $pick_keys = 0 ] && t="Keep mine"
                option $n "Window keys" "$t" "$([ $pick_keys = 1 ] && echo "Super + Q terminal, C close, E files, F browser, arrows, 1 to 0. They replace yours where they match." || echo "Your window and app keys stay. Driftline sets only its own.")" ;;
        esac; done
        put "${D}Up and down move   Left and right change   Enter installs   Esc goes back"; flush; key
        n=1; case $K in
            up | k) pos=$(((pos + ${#rows[@]} - 1) % ${#rows[@]})); continue ;; down | j) pos=$(((pos + 1) % ${#rows[@]})); continue ;;
            enter) return 0 ;; esc) return 1 ;; q | Q) quit ;; left | h) n=-1 ;; right | l | space) ;; *) continue ;; esac
        case ${rows[pos]} in
            lang) turn pick_lang $n en uk de es pl ;; screen) turn pick_screen $n "${names[@]}" ;; others) turn pick_others $n all bars none ;;
            size) turn pick_size $n 70 80 90 100 110 125 150 ;; keys) pick_keys=$((1 - pick_keys)) set_keys=1 ;; esac
    done
}

# ── кроки ──
STEPS=() NAMES=() STATE=()
step() { NAMES+=("$1"); STEPS+=("$2"); STATE+=(wait); }
do_packages() {
    if [ $fam != arch ]; then
        as_root "sudo -n" $PLAN || return
        local bad; bad=$(for c in $CORE; do have $c || echo $c; done | xargs)
        [ -z "$bad" ] || { rm -f "$SKIPPED"; echo "Driftline can't get: $bad"; return 1; }
        [[ " ${PLAN,,} " != *" network"*"manager "* ]] || systemctl is-active -q systemd-networkd wicked iwd dhcpcd connman || sudo -n systemctl enable --now NetworkManager.service || true
        return 0
    fi
    # система давно не оновлювалась, і людина погодилась оновити її разом із цим
    if [ $upgrade = 1 ]; then sudo -n pacman -Syu --needed --noconfirm $PLAN || return; else sudo -n pacman -S --needed --noconfirm $PLAN || return; fi
    # щойно поставлений Bluetooth сам не вмикається; без адаптера служба просто не запуститься
    [[ " $PLAN " != *" bluez "* ]] || sudo -n systemctl enable --now bluetooth.service || true
    # NetworkManager теж: без нього меню Wi-Fi порожнє. Якщо мережею вже хтось керує, не чіпаємо, щоб не обірвати зв'язок
    [[ " $PLAN " != *" networkmanager "* ]] || systemctl is-active -q systemd-networkd iwd dhcpcd connman || sudo -n systemctl enable --now NetworkManager.service || true
}
clone() { # у тимчасову теку поряд: обірване завантаження не лишає половини
    mkdir -p "$(dirname "$2")"; rm -rf "$2.part"
    git clone --progress "$1" "$2.part" && [ -f "$2.part/$3" ] && { [ ! -e "$2" ] || rmdir "$2"; } && mv -T "$2.part" "$2" && return
    rm -rf "$2.part"; return 1
}
do_shell() { clone "$SHELL_REPO" "$dir" shell.qml && { count_me; true; }; }
# скільки разів поставили Driftline: GitHub сам рахує завантаження порожнього файлика з випуску. Про людину нічого не надсилаємо. DO_NOT_TRACK=1 вимикає
count_me() { [ -n "${DO_NOT_TRACK:-}" ] || curl -fsSL -m 8 -o /dev/null "$SHELL_REPO/releases/latest/download/installs.txt" 2> /dev/null; }
do_choices() { # shell.qml прочитає це при найпершому запуску, driftline.lua читає base.lua
    printf '{%s"panelScreen": "%s", "others": "%s", "uiScale": %s}\n' "${pick_lang:+\"lang\": \"$pick_lang\", }" "$pick_screen" "$pick_others" "$pick_size" > "$dir/first.json" &&
        { [ $pick_keys = 1 ] && echo "return true" || echo "return false"; } > "$dir/base.lua"
}
do_slack() { clone "$SLACK_REPO" "$slack" Pane.qml; }
reload() { bash "$dir/scripts/ctl.sh" reload || hyprctl reload || true; }
do_slack_setup() { bash "$slack/install.sh" && reload; }   # reload: з'являється Super + E
pull() {
    git -C "$1" fetch --progress origin main && git -C "$1" merge --ff-only FETCH_HEAD && return
    # історію main переписували: випуск із тегом з'єднує стару й нову, тому старі встановлення йдуть через нього
    local tag; tag=$(git -C "$1" ls-remote --tags --refs --sort=-v:refname origin 'v*' | head -1 | sed 's,.*refs/tags/,,')
    [ -n "$tag" ] && git -C "$1" fetch --progress origin "refs/tags/$tag" && git -C "$1" merge --ff-only FETCH_HEAD
}
here() { # номери панелей саме з цієї теки. Не за назвою процесу: після падіння вона інша, а driftline-slack починається так само
    qs list --all --json 2> /dev/null | python3 -c 'import json, os, sys
try: l = json.load(sys.stdin)
except ValueError: l = []
for i in l:
    if os.path.realpath(i["config_path"]) == os.path.realpath(sys.argv[1] + "/shell.qml"): print(i["pid"])' "$dir" 2> /dev/null
}
do_update() {
    local old; old=$(here | head -1)
    # заміна файлів одразу перечитує панель і обірвала б запис екрана
    [ -z "$old" ] || [ "$(timeout 3 qs ipc --pid "$old" call updates calm 2> /dev/null)" != no ] || { echo "Driftline is busy"; return 1; }
    pull "$dir" || return
    # панель перезапускаємо, щоб не лишилась наполовину стара
    [ -z "$old" ] || { setsid bash "$dir/scripts/run.sh" restart "$old" > /dev/null 2>&1 < /dev/null & }
    [ $linked = 0 ] || reload
}
do_slack_update() { pull "$slack" && bash "$slack/install.sh"; }
do_term() { bash "$dir/scripts/term.sh" on; }
do_walls() { # свої файли з такими самими назвами лишаються
    local t; t=$TMP/walls; rm -rf "$t"; mkdir -p "$t" "$walls" || return
    curl -fL --retry 2 -m 1800 -sS -o "$t/pack.tar" "$WALLS_URL" || { echo "Could not get the wallpapers"; return 1; }
    echo "$WALLS_SUM  $t/pack.tar" | sha256sum -c --quiet || { echo "The wallpapers arrived damaged"; return 1; }
    tar -xf "$t/pack.tar" -C "$t" --no-same-owner --wildcards 'driftline-*.jpg' || return
    local f; for f in "$t"/driftline-*.jpg; do [ -e "$walls/${f##*/}" ] || mv "$f" "$walls"/ || return; done; rm -rf "$t"
}
do_door() { bash "$dir/scripts/sddm.sh" on sudo; }
do_config() {
    if [ $WM != hyprland ]; then
        [ -f "$dir/scripts/wmkeys.py" ] || { echo "This version of Driftline only knows Hyprland. Update it first."; return 1; }
        python3 "$dir/scripts/wmkeys.py" setup $WM; return
    fi
    mkdir -p "$HYPR"
    # у NixOS зразок лише для читання, і копія була б такою ж
    [ -f "$LUA" ] || { [ -f $SAMPLE ] && cp $SAMPLE "$LUA" && chmod u+w "$LUA"; } || { echo "$SAMPLE is missing. Update Hyprland and start again."; return 1; }
    if [ -e "$LINK" ] || [ -L "$LINK" ]; then [ "$(readlink -f "$LINK")" = "$(readlink -f "$dir/driftline.lua")" ] || mv "$LINK" "$LINK.before-driftline" || return; fi
    [ -e "$LINK" ] || ln -s "$dir/driftline.lua" "$LINK" || return
    grep -qE '^[^-]*require *\(? *["'\'']driftline["'\'']' "$LUA" && return
    [ -w "$LUA" ] || { echo "hyprland.lua is read-only, add this line to it: require(\"driftline\")"; return 0; }
    [ -e "$LUA.before-driftline" ] || cp "$LUA" "$LUA.before-driftline" || return
    # дописуємо, а не переписуємо: hyprland.lua може бути посиланням у теку з dotfiles
    printf '\n-- Driftline\nrequire("driftline")\n' >> "$LUA"
}
# пакетів, які знає ця система, на серверах уже нема: списки застарілі або їх ще не завантажували
stale() { [ $fam = arch ] && [ $upgrade = 0 ] && [[ $FAILED == *do_packages* ]] && grep -qE '404|failed retrieving file|target not found|database file for .* does not exist' "$LOG.failed" 2> /dev/null; }
why() { # що пішло не так простими словами
    local t; t=$(tail -n 40 "$LOG" 2> /dev/null)
    case "$t" in
        *"Could not get the wallpapers"*) echo "The wallpapers could not be downloaded. Check the internet." ;;
        *"arrived damaged"*) echo "The wallpapers did not download completely." ;;
        *"Driftline is busy"*) echo "The screen is locked or being recorded. Finish that, then start again." ;;
        *"a password is required"*) echo "The password was not accepted in time. Start again." ;;
        *"Driftline can't get"*) echo "$os does not have a new enough version of: ${t##*"can't get: "}." ;;
        *"unable to lock database"* | *"Could not get lock"* | *"System management is locked"*) echo "Another package manager is running. Wait for it, then start again." ;;
        *"unresolvable shlib"* | *"breaks installed pkg"* | *"xbps"*"must be updated"*) echo "Your system is out of date. Run sudo xbps-install -Su first, then start again." ;;
        *"Failed to fetch"* | *"Curl error"* | *"Temporary failure"* | *"Failed to download"*) echo "Some packages could not be downloaded. Check the internet and start again." ;;
        *"404"* | *"failed retrieving file"* | *"target not found"* | *"database file for"*) [ $upgrade = 1 ] && echo "Some packages could not be downloaded. Check the internet and start again." || echo "Your system is out of date, so some packages are no longer on the servers. It has to be updated first (sudo pacman -Syu)." ;;
        *"Not possible to fast-forward"* | *"iverging"* | *"would be overwritten"*) echo "Your copy differs from the one on GitHub, so it was left as it is." ;;
        *"are in conflict"* | *"conflicting"*) echo "One of the packages conflicts with something you have. Install it by hand to choose which one stays." ;;
        *"Could not resolve host"* | *"unable to access"*) echo "GitHub could not be reached. Check the internet and start again." ;;
        *"epository"*"not found"* | *"could not read Username"*) echo "It is not available for download right now." ;;
        *) echo "Something went wrong. The log is in ${LOG/#$HOME/\~}.failed." ;;
    esac
}
part() { # скільки поточного кроку зроблено, 0–100
    local a b; case $1 in
        do_packages) if [ $fam != arch ]; then   # apt рахує сам, dnf і zypper пишуть [12/345] або (12/345)
                if [ $fam = debian ]; then a=$(grep -cE '^(Unpacking|Setting up) ' "$LOG"); b=$(sed -nE 's/.*(Installing|newly installed)[: ,]+([0-9]+).*/\2/p; s/.* ([0-9]+) newly installed.*/\1/p' "$LOG" | tail -1); echo $((a * 50 / ${b:-1000}))
                elif [ $fam = void ]; then a=$(grep -cE ": (unpacking|configuring) " "$LOG"); b=$(sed -nE "s/^([0-9]+) (downloaded|package).*/\1/p" "$LOG" | tail -1); a=$((a * 50 / ${b:-150})); echo $((a > 99 ? 99 : a))
                elif [ $fam = solus ]; then read -r a b < <(tr "\r" "\n" < "$LOG" | sed -nE "s|.*Installing ([0-9]+) */ *([0-9]+).*|\1 \2|p" | tail -1); echo $((${a:-0} * 100 / ${b:-100}))
                else read -r a b < <(tr '\r' '\n' < "$LOG" | sed -nE 's|.*[[(] *([0-9]+)/([0-9]+)[])].*|\1 \2|p' | tail -1); [ "${b:-0}" -gt 0 ] && echo $((a * 100 / b)) || echo 0; fi; return; fi
            a=$(grep -cE '^(installing|upgrading|reinstalling) ' "$LOG"); b=$(sed -n 's/^Packages (\([0-9]*\)).*/\1/p' "$LOG" | tail -1); echo $((a * 100 / ${b:-1000})) ;;
        do_shell | do_slack | do_update | do_slack_update) a=$(tr '\r' '\n' < "$LOG" | sed -n 's/^Receiving objects: *\([0-9]*\)%.*/\1/p' | tail -1); echo "${a:-0}" ;;
        do_walls) a=$(stat -c %s "$TMP/walls/pack.tar" 2> /dev/null); echo $((${a:-0} * 100 / WALLS_SIZE)) ;;
        *) echo 50 ;;
    esac
}
draw_steps() { # поступ, нижній рядок
    local i s; head_ "$1"
    for i in "${!NAMES[@]}"; do case ${STATE[i]} in
        done) put " $OK✓$N  ${NAMES[i]}" ;; fail) put " $BAD✗$N  ${NAMES[i]}" ;;
        now) s=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏); [ "${TERM:-}" = linux ] && s=(- - - / / / '|' '|' '|' '\'); put " $A${s[T % 10]}$N  $B${NAMES[i]}" ;; *) put "    $D${NAMES[i]}" ;; esac; done
    put ""; [ -n "${2:-}" ] && put "$D$2"
}
run() {
    local i n=${#STEPS[@]} p f pid code; FAILED=; REASON=
    for i in "${!STEPS[@]}"; do
        f=${STEPS[i]}; STATE[i]=now; : > "$LOG"
        if [ $f = do_slack_setup ] && [[ $FAILED == *do_slack* ]]; then STATE[i]=fail; continue; fi
        if [ $dry = 1 ]; then sleep 1.6 & else $f > "$LOG" 2>&1 < /dev/null & fi
        pid=$!; local t0=$T
        # перервати pacman посередині не можна: лишилась би заблокована база
        if [ $f = do_packages ] || [[ $f == *update ]]; then trap '' INT TERM; else trap 'kill $pid 2> /dev/null; rm -rf "$dir.part" "$slack.part"; quit "Stopped. Start it again to continue." 130' INT TERM; fi
        if [ $yes = 1 ]; then echo "${NAMES[i]}…"; else
            while kill -0 $pid 2> /dev/null; do
                size; if [ $dry = 1 ]; then p=$(((T - t0) * 5)); [ $p -gt 100 ] && p=100; elif ((T % 6 == 0)) || [ $T = $t0 ]; then p=$(part $f); fi
                draw_steps $(((i * 100 + p) / n)) "$([ $f = do_packages ] && [ $dry = 0 ] && sed -nE 's/^(installing|upgrading) ([^ .]*).*/\2/p' "$LOG" | tail -1)"; flush; key
            done; fi
        wait $pid; code=$?
        if [ $code = 0 ]; then STATE[i]=done; continue; fi
        STATE[i]=fail; FAILED+=" $f"; [ $f = do_term ] && bad_slack="The terminal look was not turned on."; [ $f = do_walls ] && bad_slack="The wallpapers are not installed."; [ $f = do_door ] && bad_slack="The login screen stays as it was."; REASON=$(why); cp "$LOG" "$LOG.failed"
        # без файлового менеджера оболонка працює; без решти далі йти нема куди
        [[ $f == do_slack* ]] || [ $f = do_term ] || [ $f = do_walls ] || [ $f = do_door ] || return 1
    done
}

started() { [ -n "$(here)" ]; }
# запускаємо лише всередині цього самого столу; після оновлення системи спершу перезавантаження
can_start() { [ $dry = 0 ] && [ $upgrade = 0 ] && [ -n "${WAYLAND_DISPLAY:-}" ] && [ "$(running)" = $WM ] && ! started; }
launch() { setsid bash "$dir/scripts/run.sh" > /dev/null 2>&1 < /dev/null & }
finish() {
    local can=0; can_start && can=1
    while :; do
        size; draw_steps 100
        if [ -n "$FAILED" ]; then wrap "$bad_slack $REASON Driftline works without it. Start this again to retry." "$BAD"; put ""; fi
        if [ $act = update ]; then put "${B}Updated. You have $(version)."; put ""; put "${D}Enter closes"; flush; key
            case $K in enter | q | Q | esc) quit "Driftline $(version)" ;; esac; continue; fi
        put "${B}Driftline is ready."; put ""
        if [ $want_auto = 1 ] || [ $linked = 1 ]; then put "Super + D          find and open apps"; { [ $had = 0 ] && [ $pick_keys = 1 ] && put "Super + Q          terminal"; }; put "Super + ,          settings"; put "Super + F1         guide to everything else"
        else put "Start it with      qs -p ${dir/#$HOME/\~}"; put "Settings           Settings in the island menu"; fi
        [ $lua = ro ] && [ $linked = 0 ] && [ $WM != hyprland ] && { put ""; wrap "One thing is left for you: $(grep -a 'read-only, add' "$LOG" | tail -1)" "$A"; }
        [ $lua = ro ] && [ $linked = 0 ] && [ $WM = hyprland ] && { put ""; wrap "One thing is left for you: add require(\"driftline\") to your hyprland.lua, it is read-only here." "$A"; }
        [ $upgrade = 1 ] && { put ""; wrap "The system was updated too, so restart the computer first." "$A"; }
        put ""; wrap "Change things in Settings. The settings.json file appears in ${dir/#$HOME/\~} after the first start." "$D"
        [ $want_slack = 1 ] && [ -z "$FAILED" ] && wrap "Log out and back in once, so every app starts using Slackwater." "$D"
        [ -n "$bars" ] && wrap "Turn off $bars, or it will overlap with Driftline." "$A"
        put ""
        if [ $can = 1 ]; then put "${D}Enter starts Driftline   Q closes"; else put "${D}Enter closes"; fi
        flush; key
        case $K in enter) [ $can = 1 ] && launch; quit "Driftline is in ${dir/#$HOME/\~}" ;; q | Q | esc) quit "Driftline is in ${dir/#$HOME/\~}" ;; esac
    done
}
failed() {
    if [ $yes = 1 ]; then echo "$REASON"; tail -n 6 "$LOG.failed"; exit 1; fi
    while :; do
        size; draw_steps 0; wrap "$REASON" "$BAD"; put ""
        while IFS= read -r l; do put "$D${l:0:W}"; done < <(tr '\r' '\n' < "$LOG.failed" | grep -v '^ *$' | tail -n 6)
        put ""; put "${D}Whole log: ${LOG/#$HOME/\~}.failed"; put ""
        if stale; then put "${B}Enter updates the whole system and goes on"; put "${D}Esc goes back to the menu   Q quits"; else put "${D}Enter goes back to the menu   Q quits"; fi
        flush; key
        if stale; then case $K in enter) upgrade=1 again=1; return ;; esc) return ;; esac; fi
        case $K in enter) return ;; q | Q | esc) quit "" 1 ;; esac
    done
}

mkdir -p "$(dirname "$LOG")" || exit 1
TMP=$(mktemp -d) || exit 1
trap 'leave_ui; rm -rf "$TMP"' EXIT
[ $act != walls ] || { walls=$into; do_walls; exit; }
upgrade=0 again=0
while :; do
    [ $again = 1 ] || { look; upgrade=0; }
    if [ $again = 1 ]; then again=0   # те саме, що вибрали, але з оновленням системи
    elif [ $yes = 1 ]; then
        [ -z "$blocked" ] || { echo "$blocked"; exit 1; }
        [ $able = 1 ] || [ -z "$(missing)" ] || [ $fam != nix ] || { echo "Add the Driftline module to your NixOS configuration first: $SHELL_REPO#nixos"; exit 1; }
        [ $able = 1 ] || [ -z "$(missing)" ] || { echo "Install these first: $(missing)"; exit 1; }
        if [ $act = update ]; then
            [ $had = 1 ] || { echo "Driftline is not installed yet."; exit 1; }
            wait; fresh || { update_text; exit; }
        else todo || { echo "Everything is already installed."; can_start && { launch; echo "Starting it now."; }; exit 0; }; fi
    else trap 'quit "" 130' INT TERM; while :; do menu; [ $act = install ] && [ $had = 0 ] || break; setup && break; done; fi
    STEPS=() NAMES=() STATE=(); PLAN=$(missing)
    [ -n "$PLAN" ] && step "Install packages" do_packages
    bad_slack="Slackwater is not installed."
    if [ $act = update ]; then
        bad_slack="Slackwater is not updated."
        is shell new && step "Update Driftline" do_update
        [ $has_slack = 1 ] && is slack new && step "Update Slackwater" do_slack_update
    else
    [ $had = 0 ] && step "Download Driftline" do_shell && step "Save your choices" do_choices
    [ $want_walls = 1 ] && [ $has_walls = 0 ] && step "Download wallpapers" do_walls
    [ $want_door = 1 ] && [ $has_door = 0 ] && step "Set up the login screen" do_door
    [ $want_auto = 1 ] && [ $linked = 0 ] && step "Add it to $WMN" do_config
    [ $want_term = 1 ] && [ $has_term = 0 ] && step "Set up the terminal" do_term
    if [ $want_slack = 1 ] && [ $has_slack = 0 ]; then [ -f "$slack/install.sh" ] || step "Download Slackwater" do_slack; step "Make Slackwater the file manager" do_slack_setup; fi
    fi
    if { [ -n "$PLAN" ] || [ $want_door = 1 ]; } && [ $dry = 0 ] && ! sudo -n true 2> /dev/null; then
        leave_ui; [ -n "$PLAN" ] && echo "Installing packages needs your password." || echo "The login screen is a system file, so it needs your password."
        if [ $yes = 1 ]; then sudo -v || exit 1; else sudo -v <&3 || { echo "Nothing was installed."; exit 1; }; fi
    fi
    [ $yes = 1 ] || enter_ui
    if run; then
        [ $yes = 0 ] && finish
        [ -z "$FAILED" ] || { echo "$bad_slack $REASON"; exit 1; }
        [ $act = update ] && { echo "Updated. You have $(version)."; exit; }
        grep -a 'read-only, add' "$LOG" 2> /dev/null | tail -1
        echo "Driftline is ready in $dir"
        [ -n "$bars" ] && echo "Turn off $bars, or it will overlap with Driftline."
        can_start && { launch; echo "Starting it now."; }
        exit 0
    fi
    failed; leave_ui
done
}
main "$@"
