#!/usr/bin/env python3
# Prepare AI attachments from drag-and-drop or the clipboard. File contents are
# copied locally now, so a queued message cannot lose a file before it is sent.
import json
import mimetypes
import os
import shutil
import subprocess
import sys
sys.dont_write_bytecode = True
import time
import uuid
from pathlib import Path
from urllib.parse import unquote, urlparse

import aifiles


STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "driftline")
UPLOADS = os.path.join(STATE, "ai-uploads")
MAX_FILE = 25 * 1024 * 1024
MAX_BATCH = 10
KEEP_SECONDS = 7 * 24 * 60 * 60


class Bad(Exception):
    pass


def output(**data):
    print(json.dumps(data, ensure_ascii=False), flush=True)


def mime_of(path):
    # картинки впізнаємо за вмістом: на чужому типі сервер відмовить
    try:
        real = subprocess.run(["file", "--brief", "--mime-type", "--", path], capture_output=True, text=True, timeout=3, check=True).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        real = ""
    if real.startswith("image/") or real == "application/pdf":
        return real
    return mimetypes.guess_type(path)[0] or real or "application/octet-stream"


def is_text(path):
    try:
        with open(path, "rb") as stream:
            data = stream.read()
        data.decode("utf-8")
        return b"\0" not in data
    except (OSError, UnicodeError):
        return False


def kind_of(mime, path):
    if mime == "application/pdf":
        return "pdf"
    # .svg, .sql, .ts та інше: якщо всередині текст, то це текст
    if is_text(path):
        return "text"
    return "image" if mime.startswith("image/") else "file"


def picture(source, mime):
    """Копія картинки, яку візьме будь-яка модель: (адреса, тип). Великі зменшуємо, незвичні робимо JPEG."""
    good = {"image/png": ".png", "image/jpeg": ".jpg", "image/webp": ".webp", "image/gif": ".gif"}
    try:
        size = subprocess.run(["magick", "identify", "-ping", "-format", "%w %h\n", source + "[0]"], capture_output=True, text=True, timeout=15, check=True).stdout.split()
        big = max(int(size[0]), int(size[1])) > 2048
    except FileNotFoundError:
        big = False
    except (OSError, subprocess.SubprocessError, ValueError, IndexError):
        raise Bad("unsupported")
    stored = os.path.join(UPLOADS, uuid.uuid4().hex + good.get(mime, ".jpg"))
    if mime in good and not big and os.path.getsize(source) <= 3_500_000:
        shutil.copyfile(source, stored)
        return stored, mime
    stored = os.path.splitext(stored)[0] + ".jpg"
    try:
        subprocess.run(["magick", source + "[0]", "-auto-orient", "-resize", "2048x2048>", "-background", "white", "-flatten", "-quality", "88", stored], capture_output=True, timeout=40, check=True)
    except (OSError, subprocess.SubprocessError):
        raise Bad("unsupported")
    return stored, "image/jpeg"


def pdf_text(source):
    try:
        text = subprocess.run(["pdftotext", "-layout", "--", source, "-"], capture_output=True, timeout=40, check=True).stdout.decode("utf-8", "replace")
    except FileNotFoundError:
        raise Bad("nopdf")
    except (OSError, subprocess.SubprocessError):
        raise Bad("unsupported")
    if not text.strip():
        raise Bad("pdfempty")
    stored = os.path.join(UPLOADS, uuid.uuid4().hex + ".txt")
    with open(stored, "x", encoding="utf-8") as target:
        target.write(text)
    return stored


def clean():
    if not os.path.isdir(UPLOADS):
        return
    old = time.time() - KEEP_SECONDS
    for path in Path(UPLOADS).iterdir():
        try:
            if path.stat().st_mtime < old and path.is_file():
                path.unlink()
        except OSError:
            pass


def store_file(path):
    real = os.path.realpath(os.path.expanduser(path))
    if not os.path.isfile(real):
        raise Bad("missing")
    if aifiles.secret(real):
        raise Bad("secret")
    size = os.path.getsize(real)
    if size > MAX_FILE:
        raise Bad("too_large")
    mime = mime_of(real)
    kind = kind_of(mime, real)
    if kind == "file":
        raise Bad("unsupported")
    os.makedirs(UPLOADS, mode=0o700, exist_ok=True)
    if kind == "image":
        stored, mime = picture(real, mime)
    elif kind == "pdf":
        stored, kind = pdf_text(real), "text"
    else:
        stored = os.path.join(UPLOADS, uuid.uuid4().hex + ".txt")
        shutil.copyfile(real, stored)
    os.chmod(stored, 0o600)
    return {
        "path": stored,
        "name": os.path.basename(real),
        "size": size,
        "mime": mime,
        "kind": kind,
    }


def paths_from(value):
    if not isinstance(value, str):
        raise Bad("bad_path")
    value = value.strip()
    if value.startswith("file:"):
        parsed = urlparse(value)
        if parsed.scheme != "file" or parsed.netloc not in ("", "localhost"):
            raise Bad("bad_path")
        value = unquote(parsed.path)
    if "\0" in value:
        raise Bad("bad_path")
    return value


def paste(*args, wait=5):
    got = subprocess.run(["wl-paste", "--no-newline", *args], capture_output=True, timeout=wait)
    return got.stdout if got.returncode == 0 else b""


def clipboard():
    types = paste("--list-types", wait=3).decode("utf-8", "replace").split("\n")
    # файли, скопійовані у файловому менеджері
    raw = paste("--type", "text/uri-list").decode("utf-8", "replace") if "text/uri-list" in types else ""
    plain = next((t for t in ("text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "TEXT", "STRING") if t in types), "")
    text = paste("--type", plain).decode("utf-8", "replace") if plain and not raw else ""
    lines = [x.strip() for x in (raw or text).splitlines() if x.strip() and not (raw and x.startswith("#"))]
    if lines and all(x.startswith("file:") for x in lines):
        if len(lines) > MAX_BATCH:
            raise Bad("too_many")
        return {"files": [store_file(paths_from(x)) for x in lines]}
    if raw and plain:
        text = paste("--type", plain).decode("utf-8", "replace")
    # таблиці й редактори кладуть поруч і текст, і його картинку: людина чекає на текст
    if text or raw:
        return {"text": text or raw}
    image = next((t for t in ("image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/tiff") if t in types), None)
    if not image:
        raise Bad("clipboard_empty")
    data = paste("--type", image, wait=15)
    if not data:
        raise Bad("clipboard_empty")
    if len(data) > MAX_FILE:
        raise Bad("too_large")
    os.makedirs(UPLOADS, mode=0o700, exist_ok=True)
    source = os.path.join(UPLOADS, uuid.uuid4().hex + ".tmp")
    try:
        with open(source, "xb") as target:
            target.write(data)
        stored, mime = picture(source, image)
    finally:
        if os.path.exists(source):
            os.unlink(source)
    os.chmod(stored, 0o600)
    return {"files": [{"path": stored, "name": "clipboard" + os.path.splitext(stored)[1], "size": os.path.getsize(stored), "mime": mime, "kind": "image"}]}


def main():
    request = json.loads(sys.stdin.readline() or "{}")
    clean()
    if request.get("mode") == "paste":
        output(**clipboard())
        return
    values = request.get("files")
    if not isinstance(values, list) or not values:
        raise Bad("missing")
    if len(values) > MAX_BATCH:
        raise Bad("too_many")
    output(files=[store_file(paths_from(value)) for value in values])


try:
    main()
except Bad as error:
    output(error=str(error))
except (OSError, subprocess.SubprocessError, TimeoutError, ValueError, TypeError):
    output(error="read_failed")
