#!/usr/bin/env python3
"""Присет, опублікований просто із сайту: картинки два дні лежать на сервері входу. Забираємо їх сюди, міняємо адреси в заявці й ставимо мітку look.
Файли лежать у refs/looks/<номер>, окремо від гілок: git clone їх не качає."""
import base64, json, os, re, sys, urllib.error, urllib.request
REPO = os.environ["REPO"]; API = os.environ.get("API", "https://api.github.com") + "/repos/" + REPO
BOX = os.environ.get("BOX", "https://driftline-login.driftline-shell.workers.dev") + "/f/"
FILE = re.escape(BOX) + r"[0-9a-f]{32}\.jpg"


def ask(path, body=None, method=None):
    q = urllib.request.Request(API + path, method=method, data=None if body is None else json.dumps(body).encode(), headers={"Authorization": "Bearer " + os.environ["GH_TOKEN"], "Accept": "application/vnd.github+json", "User-Agent": "driftline"})
    with urllib.request.urlopen(q, timeout=60) as r: return json.load(r)


def picture(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "driftline"}), timeout=60) as r: b = r.read(12000001)
    if len(b) > 12000000 or not b.startswith(b"\xff\xd8\xff"): raise ValueError("not a picture: " + url)
    return b


def take(i):
    body = (i["body"] or "").replace("\r", ""); part = lambda k: (re.findall(rf"^### {k}\n+!\[\]\(({FILE})\)$", body, re.M) or [None])[0]
    links = {"shot.jpg": part("Screenshot of the desktop"), "wall.jpg": part("Wallpaper")}
    if not links["shot.jpg"] or not body.startswith("### Look code\n\n```text\ndriftline1:"): return
    tree = [{"path": n, "mode": "100644", "type": "blob", "sha": ask("/git/blobs", {"content": base64.b64encode(picture(u)).decode(), "encoding": "base64"})["sha"]} for n, u in links.items() if u]
    me = {"name": "driftline", "email": "z0350147-del@users.noreply.github.com"}
    c = ask("/git/commits", {"message": f"look {i['number']}", "tree": ask("/git/trees", {"tree": tree})["sha"], "parents": [], "author": me, "committer": me})["sha"]
    ref = f"refs/looks/{i['number']}"
    try: ask("/git/refs", {"ref": ref, "sha": c})
    except urllib.error.HTTPError as e:
        if e.code != 422: raise
        ask("/git/" + ref, {"sha": c, "force": True}, "PATCH")
    for n, u in links.items():
        if u: body = body.replace(u, f"https://raw.githubusercontent.com/{REPO}/{c}/{n}")
    ask(f"/issues/{i['number']}", {"body": body, "labels": [l["name"] for l in i["labels"]] + ["look"]}, "PATCH")
    print("look", i["number"], c)


bad = 0
for i in ask("/issues?state=open&sort=created&direction=desc&per_page=50"):
    if "pull_request" in i or BOX not in (i["body"] or ""): continue
    try: take(i)
    except (OSError, ValueError, KeyError) as e: bad += 1; print("look", i["number"], "не вийшло:", e, file=sys.stderr)
