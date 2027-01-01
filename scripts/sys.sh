#!/usr/bin/env bash
# sys.sh suspend | reboot | poweroff     сон, перезапуск, вимкнення
# sys.sh on <служба>                      чи працює служба: NetworkManager, iwd, bluetooth
# sys.sh enable <служба>                  увімкнути її зараз і надалі (від root)
# Не скрізь є systemd: у Void служби тримає runit, в Artix, Alpine й Gentoo часто OpenRC, а живленням керує elogind
case $1 in
    suspend | reboot | poweroff)
        # на NixOS і подібних systemctl є завжди; де його нема, ті самі слова розуміє loginctl
        if [ -d /run/systemd/system ] || ! command -v loginctl > /dev/null; then exec systemctl "$1"; else exec loginctl "$1"; fi ;;
    on)
        if [ -d /run/systemd/system ]; then exec systemctl is-active -q "$2"; fi
        case $2 in bluetooth) p=bluetoothd ;; *) p=$2 ;; esac
        pgrep -x "$p" > /dev/null ;;
    enable)
        if [ -d /run/systemd/system ]; then exec systemctl enable --now "$2"; fi
        for s in "$2" "${2}d"; do
            if [ -d "/etc/sv/$s" ]; then [ -e "/var/service/$s" ] || ln -s "/etc/sv/$s" /var/service/; exit
            elif [ -x "/etc/init.d/$s" ] && command -v rc-update > /dev/null; then rc-update add "$s" default; exec rc-service "$s" start; fi
        done
        exit 1 ;;
    *) exit 1 ;;
esac
