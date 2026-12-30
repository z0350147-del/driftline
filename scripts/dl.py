# швидкість (байти з мережі) та гра, яку зараз качає Steam
import glob, json, os, re

home = os.path.expanduser("~")
out = {"rx": 0, "name": "", "left": 0, "total": 0}
try:
    iface = next(l.split()[0] for l in open("/proc/net/route").readlines()[1:] if l.split()[1] == "00000000")
    out["rx"] = int(open(f"/sys/class/net/{iface}/statistics/rx_bytes").read())
except (OSError, StopIteration):
    pass

libs = set()
for root in (".local/share/Steam", ".steam/steam", ".var/app/com.valvesoftware.Steam/.local/share/Steam"):
    base = os.path.realpath(os.path.join(home, root))
    libs.add(base)
    try:
        libs.update(os.path.realpath(p) for p in re.findall(r'"path"\s+"([^"]+)"', open(base + "/steamapps/libraryfolders.vdf").read()))
    except OSError:
        pass

best = 0
for lib in libs:
    for f in glob.glob(glob.escape(lib) + "/steamapps/appmanifest_*.acf"):
        try:
            d = dict(re.findall(r'"(\w+)"\s+"([^"]*)"', open(f, errors="ignore").read()))
            total, done = int(d["BytesToDownload"]), int(d["BytesDownloaded"])
            when = os.path.getmtime(f)
        except (OSError, KeyError, ValueError):
            continue
        if done < total and when > best and os.path.isdir(f"{lib}/steamapps/downloading/{d.get('appid')}"):
            best = when
            out.update(name=d.get("name", "Steam"), left=total - done, total=total)
print(json.dumps(out))
