# place.py: місто й координати за часовим поясом. Усе з файлів системи, в інтернет не ходить
import filecmp, json, os, re
base = next((d for d in ("/usr/share/zoneinfo/", "/etc/zoneinfo/") if os.path.exists(d + "zone.tab")), "/usr/share/zoneinfo/")      # друге — NixOS
here = os.path.realpath("/etc/localtime")
rows = [l.rstrip("\n").split("\t") for l in open(base + "zone.tab", encoding="utf-8") if l[0] != "#"]
name = here.split("zoneinfo/")[-1]
# старі назви (Europe/Kiev) у списку немає: шукаємо той самий пояс під новою
row = next((r for r in rows if r[2] == name), None) or next((r for r in rows if os.path.exists(base + r[2]) and filecmp.cmp(here, base + r[2], False)), None)
def deg(s):
    d = s[1:]; w = len(d) - (2 if len(d) < 6 else 4)
    return round((-1 if s[0] == "-" else 1) * (int(d[:w]) + int(d[w:w + 2]) / 60), 2)
if row:
    a, b = re.match(r"([+-]\d+)([+-]\d+)", row[1]).groups()
    print(json.dumps({"city": row[2].split("/")[-1].replace("_", " "), "lat": deg(a), "lon": deg(b)}))
