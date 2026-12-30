"""Обновление от начала до конца на копии проекта: python3 tests/update_check.py"""
import functools, http.server, json, os, re, shutil, subprocess, sys, tempfile, threading
G = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OS_NAME, PRESET = ("macOS", "macOS") if sys.platform == "darwin" else ("Linux", "Windows")
tmp = tempfile.mkdtemp(prefix="racing-update-")
web = os.path.join(tmp, "web"); os.mkdir(web)
NAME = "RacingUpdateTest" + str(os.getpid())  # своя папка настроек, настоящую не трогаем
base = os.path.expanduser("~/Library/Application Support/Godot/app_userdata/" if sys.platform == "darwin" else "~/.local/share/godot/app_userdata/")
user = os.path.join(base, NAME)
fails, hits = 0, []

def check(ok, text):
    global fails; fails += not ok; print("  ok   " if ok else "  FAIL ", text, flush=True)

def pack(version, change=None):
    d = os.path.join(tmp, "p" + version)
    shutil.copytree(ROOT, d, ignore=shutil.ignore_patterns(".git", "build", "tests"))
    p = os.path.join(d, "project.godot"); s = open(p).read()
    open(p, "w").write(s.replace('config/version="dev"', f'config/version="{version}"').replace('config/name="Racing"', f'config/name="{NAME}"'))
    if change: change(d)
    out = os.path.join(web, f"r{version.replace('.', '-')}.pck")
    subprocess.run([G, "--headless", "--path", d, "--import"], capture_output=True, timeout=90)
    r = subprocess.run([G, "--headless", "--path", d, "--export-pack", PRESET, out], capture_output=True, text=True, timeout=90)
    if not os.path.exists(out): sys.exit(r.stdout[-1500:] + r.stderr[-1500:])
    return out

def new_class(d):  # новый класс и правка старого файла должны заработать из обновления
    open(d + "/scripts/fresh.gd", "w").write('class_name Fresh\nstatic func hi() -> String:\n\treturn "новый класс работает"\n')
    p = d + "/scripts/main.gd"; s = open(p).read()
    open(p, "w").write(s.replace("	_bind_keys()\n", "	_bind_keys()\n	print(Fresh.hi())\n", 1))

def broken(d):
    p = d + "/scripts/main.gd"; s = open(p).read()
    open(p, "w").write(s.replace("	_bind_keys()\n", "	OS.kill(OS.get_process_id())\n", 1))

def publish(version, path, **bad):
    n = os.path.join(tmp, "notes"); open(n, "w").write("заметки")
    m = json.loads(subprocess.run([sys.executable, ROOT + "/tools/manifest.py", version, engine, n, f"{OS_NAME}={path}"], capture_output=True, text=True).stdout)
    m["files"][OS_NAME].update(bad); json.dump(m, open(web + "/manifest.json", "w"))

def play(frames=420):  # 420 кадров при 60 к/с: 7 секунд
    r = subprocess.run([G, "--headless", "--main-pack", first, "--max-fps", "60", "--quit-after", str(frames), "--", f"--update-url={url}"],
                       capture_output=True, text=True, timeout=60, cwd=tmp)
    out = r.stdout + r.stderr
    for l in out.splitlines():
        if "SCRIPT ERROR" in l: print("      ", l)
    m = re.search(r"^Racing (\S+)", out, re.M)
    return (m.group(1) if m else None), out

def state(): 
    p = user + "/updates/state.cfg"; return open(p).read() if os.path.exists(p) else ""

class H(http.server.SimpleHTTPRequestHandler):
    def do_GET(self): hits.append(self.path); super().do_GET()
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(H, directory=web))
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{srv.server_port}/"
v = re.match(r"(\d+)\.(\d+)(?:\.(\d+))?", subprocess.run([G, "--version"], capture_output=True, text=True).stdout.strip())
engine = f"{v[1]}.{v[2]}.{v[3] or 0}"
try:
    first, good, crash = pack("0.0.1"), pack("0.0.2", new_class), pack("0.0.3", broken)
    os.makedirs(user, exist_ok=True)
    cfg = user + "/settings.cfg"
    open(cfg, "w").write("[updates]\n\ncheck=false\n"); publish("0.0.2", good); play(150)
    check(not hits, "галочка проверки снята: игра в сеть не ходит")
    open(cfg, "w").write("[updates]\n\nauto=false\n"); play(150)
    check(hits == ["/manifest.json"], "автоустановка снята: нашла, но не скачала")
    os.remove(cfg); publish("0.0.2", good, sha256="0" * 64); play(200)
    check("0.0.2" not in state(), "файл с чужой контрольной суммой отвергнут")
    publish("0.0.2", good); a, _ = play(200)
    check(a == "0.0.1" and 'version="0.0.2"' in state(), "обновление скачано в фоне")
    b, out = play()
    check(b == "0.0.2" and "новый класс работает" in out, f"после перезапуска версия {b}, новый код работает")
    check("tries=0" in state(), "обновление признано исправным")
    quick = [play(20)[0] for _ in range(3)]
    check(quick == ["0.0.2"] * 3, "быстрый выход из игры откат не вызывает")
    publish("0.0.3", crash); play(200)
    c = [play(60)[0] for _ in range(2)]; d, _ = play(200)
    check(c == ["0.0.3"] * 2 and d == "0.0.1" and 'bad="0.0.3"' in state(), f"сломанное обновление: две попытки, затем откат на {d}")
    n = len(hits); play(200)
    check(not any("0-0-3" in h for h in hits[n:]), "сломанное больше само не ставится")
finally:
    srv.shutdown(); shutil.rmtree(tmp, ignore_errors=True)
    if os.path.basename(user).startswith("RacingUpdateTest"): shutil.rmtree(user, ignore_errors=True)
print("ИТОГ:", "всё в порядке" if not fails else f"ошибок: {fails}"); sys.exit(bool(fails))
