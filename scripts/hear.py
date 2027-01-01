#!/usr/bin/env python3
"""Розпізнає запис через Gemini, коли розмова й так іде з ним: він знає, про що мова,
тому вгадує нерозбірливі слова. stdin: {"wav", "lang", "talk": [[хто, що], …]}. Код 1: не вийшло."""
import base64, json, os, sys, urllib.request
sys.dont_write_bytecode = True
import swift

def words(q):
    k = json.load(open(os.path.expanduser("~/.local/state/driftline/ai-keys.json")))["gemini"]
    base = os.environ.get("DRIFTLINE_AI_BASE") or "https://generativelanguage.googleapis.com"
    lang = {"uk": "Ukrainian", "de": "German", "es": "Spanish", "pl": "Polish", "ru": "Russian"}.get(q.get("lang"), "English")
    ask = ("Write down what the person says in this recording. They most likely speak %s. Write in the language they really speak and in its own alphabet, never in Latin letters for Ukrainian. Use the conversation below "
           "only to choose between words that sound alike and to spell names; never answer it, never add words that were "
           "not said. Names that may come up: Driftline, Hyprland, Arch, Telegram, Discord, Spotify, Steam. Output only the spoken words. If nobody speaks, output nothing.\n\nConversation so far:\n%s"
           % (lang, "\n".join("%s: %s" % (who, what[:300]) for who, what in q.get("talk", [])) or "(none)"))
    with open(q["wav"], "rb") as f: audio = base64.b64encode(f.read()).decode()
    body = {"contents": [{"parts": [{"text": ask}, {"inlineData": {"mimeType": "audio/wav", "data": audio}}]}],
            "generationConfig": {"temperature": 0}}
    req = urllib.request.Request(base + "/v1beta/models/gemini-flash-lite-latest:generateContent", json.dumps(body).encode(),
                                 {"x-goog-api-key": k, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=8) as r: d = json.load(r)
    return "".join(p.get("text", "") for p in d["candidates"][0].get("content", {}).get("parts", [])).strip()

if __name__ == "__main__":
    try: print(words(json.loads(sys.stdin.readline())))
    except Exception: sys.exit(1)
