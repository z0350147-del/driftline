#!/usr/bin/env python3
"""Відкриті заявки з міткою look → список для сторінки спільноти. Сирий текст заявки розбирає вже сама сторінка й панель."""
import json, os, sys, urllib.request
API = "https://api.github.com/repos/" + os.environ["REPO"]


def get(path):
    out, page = [], 1
    while page < 30:
        q = urllib.request.Request(f"{API}/{path}{'&' if '?' in path else '?'}per_page=100&page={page}", headers={"Authorization": "Bearer " + os.environ["GH_TOKEN"], "Accept": "application/vnd.github+json", "User-Agent": "driftline"})
        with urllib.request.urlopen(q, timeout=40) as r: l = json.load(r)
        out += l
        if len(l) < 100: break
        page += 1
    return out


res = []
for i in get("issues?state=open&labels=look"):
    if "pull_request" in i or len(i.get("body") or "") > 40000: continue
    n = i["reactions"]["+1"]
    fans = [r["user"]["login"] for r in get(f"issues/{i['number']}/reactions?content=%2B1") if r.get("user")] if n else []
    res.append({"number": i["number"], "title": i["title"], "body": i["body"], "created_at": i["created_at"], "user": {"login": i["user"]["login"]}, "comments": i["comments"], "likes": n, "fans": sorted(fans)})
json.dump(res, sys.stdout, ensure_ascii=False, separators=(",", ":"))
