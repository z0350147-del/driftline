import json, os, sys
p = os.path.join(os.path.dirname(os.path.realpath(__file__)), "settings.json")
d = json.load(open(p))
for k, v in zip(sys.argv[1::2], sys.argv[2::2]):
    d[k] = True if v == "true" else False if v == "false" else v
json.dump(d, open(p, "w"), ensure_ascii=False, indent=2)
