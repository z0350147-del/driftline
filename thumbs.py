# thumbs.py <кеш> <тека>: готує мініатюри й друкує «картинка<TAB>мініатюра», спершу вже готові
import hashlib, os, shutil, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
out, folder = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for e in os.scandir(out):     # недороблене після вимкнення
    if e.name.endswith(".part.jpg") and time.time() - e.stat().st_mtime > 600: os.remove(e.path)
todo = []
try: files = [e for e in os.scandir(folder) if e.is_file() and e.name.lower().endswith((".jpg", ".jpeg", ".png", ".webp"))]
except OSError: sys.exit()
files.sort(key=lambda e: -e.stat().st_mtime)
for e in files:
    t = os.path.join(out, hashlib.md5(f"{e.path}|{e.stat().st_mtime_ns}".encode()).hexdigest() + ".jpg")
    if os.path.exists(t): print(e.path, t, sep="\t")
    else: todo.append((e.path, t))
print("todo", len(todo), sep="\t", flush=True)
vips = shutil.which("vipsthumbnail")
def make(job):
    src, dst = job; tmp = dst[:-4] + ".part.jpg"
    cmd = [vips, src, "--size", "480x480", "-o", tmp + "[Q=84]"] if vips else ["magick", src + "[0]", "-auto-orient", "-thumbnail", "480x480", "-quality", "84", tmp]
    try:
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
        os.replace(tmp, dst)
    except (OSError, subprocess.TimeoutExpired): dst = src    # не вийшло: покажемо оригінал
    print(src, dst, sep="\t", flush=True)
with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) // 2)) as pool: list(pool.map(make, todo))
