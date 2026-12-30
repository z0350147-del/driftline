import json, os, shutil, sys
p = os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "settings.json")
d = json.load(open(p))
for k, v in zip(sys.argv[1::2], sys.argv[2::2]):
    d[k] = True if v == "true" else False if v == "false" else v
# спершу поруч, потім заміна: панель стежить за файлом і не має побачити його порожнім
with open(p + ".new", "w") as f: json.dump(d, f, ensure_ascii=False, indent=2)
shutil.copymode(p, p + ".new")
os.replace(p + ".new", p)
