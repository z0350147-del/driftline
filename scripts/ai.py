#!/usr/bin/env python3
# розмова зі ШІ: ai.py key | forget | has | models | chat. Запит приходить JSON-рядком на вхід, відповідь іде рядками JSON.
# Ключі лежать окремо, у файлі, який читає лише власник; у налаштування, журнал і командний рядок вони не потрапляють
import http.client, json, os, socket, sys, urllib.error, urllib.request

STORE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "driftline", "ai-keys.json")
BASE = {
    "openai": "https://api.openai.com/v1",
    "claude": "https://api.anthropic.com/v1",
    "gemini": "https://generativelanguage.googleapis.com/v1beta/openai",
    "ollama": "http://localhost:11434/v1",
}
# для перевірок: сервер на цьому ж комп'ютері
if os.environ.get("DRIFTLINE_AI_BASE", "").startswith("http://127.0.0.1:"): BASE = {k: os.environ["DRIFTLINE_AI_BASE"] + "/" + k for k in BASE}
SYSTEM = ("You are the chat inside Driftline, a desktop shell for Hyprland on Linux. Reply in the language of the user. "
          "The chat window is small, so keep replies short unless asked for detail. You cannot see the screen, open files or run anything.")
# моделі Claude, для яких сервер уміє сам передати відхилений запит іншій моделі
FALLBACK = ("claude-opus-5", "claude-opus-5-5", "claude-opus-5-6", "claude-sonnet-5-5", "claude-sonnet-5-6", "claude-fable-5-1", "claude-fable-5-2")
SKIP = ("audio", "realtime", "image", "transcribe", "tts", "search", "embedding", "instruct", "moderation", "live", "robotics", "computer", "video", "omni", "veo", "imagen", "aqa")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k): return None   # ключ не має поїхати на іншу адресу


web = urllib.request.build_opener(NoRedirect)


def say(**o):
    print(json.dumps(o, ensure_ascii=False), flush=True)


def keys():
    try:
        with open(STORE) as f: d = json.load(f)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def keep(d):
    os.makedirs(os.path.dirname(STORE), exist_ok=True)
    tmp = STORE + ".new"
    try: os.unlink(tmp)
    except FileNotFoundError: pass
    with os.fdopen(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as f: json.dump(d, f)
    os.replace(tmp, STORE)


def call(who, path, key, body=None, wait=30):
    head = {"User-Agent": "driftline", "Accept": "application/json"}
    if body is not None:
        head["Content-Type"] = "application/json"
        if body.get("stream"): head["Accept"] = "text/event-stream"
    if who == "claude":
        head["x-api-key"] = key; head["anthropic-version"] = "2026-10-21"
        if body and "fallbacks" in body: head["anthropic-beta"] = "server-side-fallback-2026-07-01"
    elif key: head["Authorization"] = "Bearer " + key
    data = None if body is None else json.dumps(body).encode()
    return web.open(urllib.request.Request(BASE[who] + path, data, head), timeout=wait)


def models(who, key):
    d = json.load(call(who, "/models?limit=1000" if who == "claude" else "/models", key)).get("data") or []
    l = [(m["id"].removeprefix("models/"), m.get("created") or 0) for m in d if m.get("id")]
    if who == "openai": l = sorted((m for m in l if m[0].startswith(("gpt-", "chatgpt-", "o1", "o3", "o4")) and not any(s in m[0] for s in SKIP)), key=lambda m: -m[1])
    if who == "gemini": l = sorted((m for m in l if m[0].startswith("gemini") and not any(s in m[0] for s in SKIP)), reverse=True)
    l = [m[0] for m in l]
    want = {"openai": "gpt-6.3-astra", "claude": "claude-opus-5-6", "gemini": "gemini-helium"}.get(who)
    return l, want if want in l else (l[0] if l else "")


def events(r):
    for line in r:
        line = line.decode("utf-8", "replace").strip()
        if line.startswith("data:"):
            line = line[5:].strip()
            if line == "[DONE]": return
            try: yield json.loads(line)
            except ValueError: continue


def chat(who, key, model, talk):
    talk = [{"role": m["role"], "content": m["content"]} for m in talk]
    end = False
    if who == "claude":
        body = {"model": model, "max_tokens": 64000, "stream": True, "system": SYSTEM, "cache_control": {"type": "ephemeral"}, "messages": talk}
        if model in FALLBACK: body["fallbacks"] = "default"
        for e in events(call(who, "/messages", key, body, 300)):
            t = e.get("type")
            if t == "content_block_delta" and e["delta"].get("type") == "text_delta": say(t=e["delta"]["text"])
            elif t == "message_delta":
                why = e["delta"].get("stop_reason")
                if why == "refusal": return say(error="refusal")
                if why == "max_tokens": return say(error="cut")
            elif t == "message_stop": end = True
            elif t == "error": return say(error="server", text=(e.get("error") or {}).get("message", ""))
    elif who == "openai":
        for e in events(call(who, "/responses", key, {"model": model, "stream": True, "store": False, "instructions": SYSTEM, "input": talk}, 300)):
            t = e.get("type")
            if t in ("response.output_text.delta", "response.refusal.delta"): say(t=e.get("delta", ""))
            elif t == "response.completed": end = True
            elif t == "response.incomplete": return say(error="cut")
            elif t == "response.failed": return say(error="server", text=((e.get("response") or {}).get("error") or {}).get("message", ""))
            elif t == "error": return say(error="server", text=e.get("message") or (e.get("error") or {}).get("message", ""))
    else:
        for e in events(call(who, "/chat/completions", key, {"model": model, "stream": True, "messages": [{"role": "system", "content": SYSTEM}] + talk}, 300)):
            if e.get("error"): return say(error="server", text=str((e["error"] or {}).get("message", "")) if isinstance(e["error"], dict) else str(e["error"]))
            for c in e.get("choices") or []:
                if (c.get("delta") or {}).get("content"): say(t=c["delta"]["content"])
                why = c.get("finish_reason")
                if why == "length": return say(error="cut")
                if why == "content_filter": return say(error="refusal")
                if why: end = True
    say(done=True) if end else say(error="lost")


def trouble(who, e):
    text = ""
    try:
        d = json.loads(e.read(20000)); d = d[0] if isinstance(d, list) else d
        d = d.get("error") or {}; text = d.get("message", "") if isinstance(d, dict) else str(d)
    except (ValueError, OSError, AttributeError, IndexError): pass
    c = e.code
    # Gemini на поганий ключ відповідає 400
    if c == 401 or (who == "gemini" and c == 400 and "api key" in text.lower()): return say(error="key")
    say(error={402: "money", 403: "denied", 404: "model", 413: "long", 429: "limit"}.get(c, "server" if c >= 500 else "bad"), text=text[:300])


def main():
    what = sys.argv[1]
    if what == "has": return say(has=sorted(k for k, v in keys().items() if v))
    q = json.loads(sys.stdin.readline()); who = q["who"]; key = keys().get(who, "")
    if who not in BASE: return say(error="bad")
    if what == "forget":
        d = keys(); d.pop(who, None); keep(d); return say(ok=True)
    try:
        if what == "key":     # спершу перевіряємо, тоді зберігаємо
            key = "".join(q["key"].split())
            if not key.isascii() or not key.isprintable(): return say(error="key")
            l, best = models(who, key)
            d = keys(); d[who] = key; keep(d); say(models=l, best=best, saved=True)
        elif what == "models":
            l, best = models(who, key); say(models=l, best=best)
        elif what == "chat": chat(who, key, q["model"], q["talk"])
    except urllib.error.HTTPError as e: trouble(who, e)
    except (TimeoutError, socket.timeout): say(error="slow")
    except (urllib.error.URLError, http.client.HTTPException, OSError): say(error="noollama" if who == "ollama" else "net")
    except (KeyError, ValueError, TypeError): say(error="bad")


main()
