"""Лобби от начала до конца, две копии игры: python3 tests/lobby_check.py"""
import os, subprocess, sys, time
G = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def run(*a): return subprocess.Popen([G, "--headless", "--path", root, "-s", "tests/lobby_probe.gd", "--", *a, "--bot", "--port=7791"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
ps = [run("--host", "--car=one1")]; time.sleep(3); ps.append(run("--join=127.0.0.1", "--car=p72"))
outs = []
for p in ps:
    try: outs.append(p.communicate(timeout=50)[0])
    except subprocess.TimeoutExpired: p.kill(); outs.append(p.communicate()[0] + "\n  FAIL  зависло")
for o in outs: print(*[l for l in o.splitlines() if l.startswith("  ") and ("ok " in l or "FAIL" in l) or "SCRIPT ERROR" in l or "ERROR: Condition" in l], sep="\n")
cars = [[l for l in o.splitlines() if l.startswith("CARS")] for o in outs]
bad = cars[0] != cars[1] or not cars[0] or any("FAIL" in o or "SCRIPT ERROR" in o or "КОНЕЦ" not in o for o in outs)
print("  машины:", *cars[0]); print("ИТОГ:", "ОШИБКА" if bad else "всё в порядке"); sys.exit(bad)
