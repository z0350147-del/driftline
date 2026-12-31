#!/usr/bin/env python3
# Prepare AI attachments from drag-and-drop or the clipboard. File contents are
# copied locally now, so a queued message cannot lose a file before it is sent.
import json
import mimetypes
import os
import shutil
import subprocess
import sys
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
    mime, _ = mimetypes.guess_type(path)
    if mime:
        return mime
    try:
        return subprocess.run(
            ["file", "--brief", "--mime-type", "--", path],
            capture_output=True, text=True, timeout=3, check=True,
        ).stdout.strip() or "application/octet-stream"
    except (OSError, subprocess.SubprocessError):
        return "application/octet-stream"


def kind_of(mime):
    if mime in ("image/png", "image/jpeg", "image/webp", "image/gif"):
        return "image"
    if mime == "application/pdf":
        return "pdf"
    if mime.startswith("text/") or mime in {
        "application/json", "application/xml", "application/javascript",
        "application/x-sh", "application/x-yaml",
    }:
        return "text"
    return "file"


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
        raise Bad("Цього файла більше немає")
    if aifiles.secret(real):
        raise Bad("Файли з ключами або паролями не можна додавати до чату")
    size = os.path.getsize(real)
    if size > MAX_FILE:
        raise Bad("Файл більший за 25 МБ")
    mime = mime_of(real)
    kind = kind_of(mime)
    if kind == "file":
        raise Bad("Цей тип файла поки не підтримується")
    os.makedirs(UPLOADS, mode=0o700, exist_ok=True)
    ext = Path(real).suffix.lower()[:12]
    if len(ext) > 1 and not ext[1:].replace("_", "").isalnum():
        ext = ""
    stored = os.path.join(UPLOADS, uuid.uuid4().hex + ext)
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
        raise Bad("Некоректна адреса файла")
    value = value.strip()
    if value.startswith("file:"):
        parsed = urlparse(value)
        if parsed.scheme != "file" or parsed.netloc not in ("", "localhost"):
            raise Bad("Цю адресу файла не можна додати")
        value = unquote(parsed.path)
    if "\0" in value:
        raise Bad("Некоректна адреса файла")
    return value


def clipboard():
    types = subprocess.run(
        ["wl-paste", "--list-types"], capture_output=True, text=True, timeout=3, check=True,
    ).stdout.splitlines()
    image_types = ("image/png", "image/jpeg", "image/webp")
    image = next((mime for mime in image_types if mime in types), None)
    if image:
        data = subprocess.run(
            ["wl-paste", "--no-newline", "--type", image],
            capture_output=True, timeout=10, check=True,
        ).stdout
        if not data:
            raise Bad("Буфер обміну порожній")
        if len(data) > MAX_FILE:
            raise Bad("Зображення більше 25 МБ")
        os.makedirs(UPLOADS, mode=0o700, exist_ok=True)
        ext = {"image/png": ".png", "image/jpeg": ".jpg", "image/webp": ".webp"}[image]
        stored = os.path.join(UPLOADS, uuid.uuid4().hex + ext)
        with open(stored, "xb") as target:
            target.write(data)
        os.chmod(stored, 0o600)
        return {"files": [{
            "path": stored,
            "name": "clipboard" + ext,
            "size": len(data),
            "mime": image,
            "kind": "image",
        }]}

    text = subprocess.run(
        ["wl-paste", "--no-newline"], capture_output=True, text=True, timeout=5, check=True,
    ).stdout
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    if lines and all(line.startswith("file:") for line in lines):
        return {"files": [store_file(paths_from(line)) for line in lines[:MAX_BATCH]]}
    return {"text": text}


def main():
    request = json.loads(sys.stdin.readline() or "{}")
    clean()
    if request.get("mode") == "paste":
        output(**clipboard())
        return
    values = request.get("files")
    if not isinstance(values, list) or not values:
        raise Bad("Немає файлів")
    if len(values) > MAX_BATCH:
        raise Bad("За раз можна додати не більше 10 файлів")
    output(files=[store_file(paths_from(value)) for value in values])


try:
    main()
except Bad as error:
    output(error=str(error))
except (OSError, subprocess.SubprocessError, TimeoutError, ValueError, TypeError):
    output(error="Не вдалося прочитати буфер або файл")
