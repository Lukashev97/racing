"""Две копии игры на одном Mac: python3 tests/net_check.py [задержка приёма, мс]"""
import bisect, os, subprocess, sys, tempfile, time
G = "/Applications/Godot.app/Contents/MacOS/Godot"
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lag = float(sys.argv[1]) if sys.argv[1:] and sys.argv[1] != "versions" else 0
if "versions" in sys.argv:  # разные версии игры не должны соединяться
    ps = [subprocess.Popen([G, "--headless", "--path", root, "-s", "tests/net_probe.gd", "--", *a, "--bot", "--versions", "--port=7792"], stdout=subprocess.PIPE, text=True)
          for a in (["--host", "--as=0.3.0"], ["--join=127.0.0.1", "--as=0.4.0"])]
    outs = [p.communicate(timeout=40)[0] for p in ps]
    for o in outs: print("  ", *[l for l in o.splitlines() if l.startswith("VERSIONS")])
    ok = all("разные" in o for o in outs); print("разные версии:", "в порядке" if ok else "ОШИБКА"); sys.exit(not ok)
def run(arg, car):
    log = tempfile.TemporaryFile("w+")  # не канал: он переполняется, и игра замирает
    return log, subprocess.Popen([G, "--headless", "--path", root, "-s", "tests/net_probe.gd", "--", arg, f"--car={car}", "--bot", f"--lag={lag}", "--port=7793"],
                            stdout=log, stderr=subprocess.STDOUT, text=True)
cars = sys.argv[2:4] or ["one1", "p72"]  # машины хоста и друга
host = run("--host", cars[0]); time.sleep(1.5); client = run("--join=127.0.0.1", cars[1])
outs = []
for log, p in (host, client):
    try: p.wait(timeout=40)
    except subprocess.TimeoutExpired: p.kill(); p.wait()
    log.seek(0); outs.append(log.read())
own, seen, clocks = {}, {}, []
for side, out in enumerate(outs):
    clk = {}
    for line in out.splitlines():
        if line.startswith("P "):
            f = line.split(); t = float(f[1]); xyz = tuple(map(float, f[4:7]))
            if float(f[7]) > 0.5: (own if f[3] == "1" else seen).setdefault(int(f[2]), []).append((t, xyz))
            clk[t] = float(f[7])
        elif "ERROR" in line or "RTT" in line: print("  ", ["хост  ", "клиент"][side], line)
    clocks.append(clk)
bad = len(own) != 6 or len(seen) != 6 or "MENU Друг вышел из игры" not in outs[1]
kn = [o.split("KNOCKS ")[1].split()[0] if "KNOCKS " in o else "?" for o in outs]
bad |= kn[0] != kn[1] or kn[0] in "?01"
picks = [next((l for l in o.splitlines() if l.startswith("CARS")), "?") for o in outs]
print("   машины:", picks[0][5:])
if picks[0] != picks[1] or f"1:{cars[0]}:" not in picks[0] or f"2:{cars[1]}:" not in picks[0]: bad = True; print("   ОШИБКА: у друга", picks[1])
print("   нокдаунов видно: хост", kn[0], "клиент", kn[1])
tk = [int(o.split("TAKES ")[1].split()[0]) if "TAKES " in o else -9 for o in outs]
bad |= min(tk) < 1 or abs(tk[0] - tk[1]) > 1  # последний буст мог быть ещё в пути
print("   бустов подобрано: хост", tk[0], "клиент", tk[1])
for i in sorted(seen):
    o = own.get(i, []); ts = [t for t, _ in o]; errs = []
    for t, p in seen[i]:
        k = bisect.bisect(ts, t)
        if 0 < k < len(ts):
            a, b = o[k-1], o[k]; w = (t - a[0]) / (b[0] - a[0])
            errs.append(sum((a[1][j] + (b[1][j]-a[1][j])*w - p[j])**2 for j in range(3)) ** .5)
    errs.sort()
    if len(errs) < 100: bad = True; print("   мало данных", i, len(errs)); continue
    med, p95 = errs[len(errs)//2], errs[int(len(errs)*.95)]
    print(f"   машина {i}: ошибка позиции медиана {med:.2f} м, 95% {p95:.2f} м, максимум {errs[-1]:.2f} м ({len(errs)} замеров)")
    bad |= p95 > 3.0
if all(clocks):
    d = [clocks[1][t] - min(clocks[0].items(), key=lambda kv: abs(kv[0]-t))[1] for t in list(clocks[1])[20:200:20]]
    print(f"   расхождение часов гонки {sum(d)/len(d)*1000:.0f} мс")
print("задержка", lag, "мс:", "ОШИБКА" if bad else "в порядке"); sys.exit(bad)
