#!/usr/bin/env python3
"""Якою мовою людина, мабуть, говорить, коли сама не сказала: за розкладками клавіатури й мовою системи.
Панель часто стоїть англійською, а говорять рідною."""
import json, os, re, subprocess

CODE = {"ua": "uk", "de": "de", "es": "es", "latam": "es", "pl": "pl", "ru": "ru"}
NAME = {"ukrainian": "uk", "german": "de", "spanish": "es", "polish": "pl", "russian": "ru"}


def run(*cmd):
    try: return subprocess.run(cmd, capture_output=True, text=True, timeout=2).stdout
    except (OSError, subprocess.SubprocessError): return ""


def layouts():
    """Розкладки по черзі, як їх бачить віконний менеджер."""
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        try: return [x.strip() for k in json.loads(run("hyprctl", "-j", "devices"))["keyboards"] for x in k["layout"].split(",")]
        except (ValueError, KeyError, TypeError): pass
    names = run("swaymsg", "-t", "get_inputs") if os.environ.get("SWAYSOCK") else run("niri", "msg", "keyboard-layouts") if os.environ.get("NIRI_SOCKET") else ""
    if names: return re.findall(r"ukrainian|german|spanish|polish|russian", names.lower())
    m = re.search(r"X11 Layout:\s*(\S+)", run("localectl", "status"))
    return (os.environ.get("XKB_DEFAULT_LAYOUT") or (m[1] if m else "")).split(",")


def guess():
    for x in layouts():
        if x in CODE or x in NAME: return CODE.get(x) or NAME[x]
    here = (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")[:2]
    return here if here in CODE.values() else "en"


if __name__ == "__main__":
    print(guess())
