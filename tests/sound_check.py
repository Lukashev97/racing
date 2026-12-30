"""Уровни, перегруз и швы петель: python3 tests/sound_check.py"""
import glob, math, os, sys, wave
from array import array
bad = 0
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOOPS = {"engine_low", "engine_mid", "engine_high", "screech", "nitro_loop", "wind", "scrape"}
for p in sorted(glob.glob(root + "/sounds/*.wav")):
    name = os.path.basename(p)[:-4]; w = wave.open(p); x = array("h", w.readframes(w.getnframes()))
    rms = 20 * math.log10((sum(v * v for v in x) / len(x)) ** .5 / 32768); peak = max(map(abs, x)) / 32768
    steps = sorted(abs(a - b) for a, b in zip(x, x[1:])); seam = abs(x[0] - x[-1])
    ok = peak < .95 and rms > -32 and (seam <= steps[int(len(steps) * .999)] if name in LOOPS else abs(x[-1]) < 400)
    bad += not ok; print("  ok   " if ok else "  FAIL ", f"{name:12} {len(x)/44100:.2f} с, громкость {rms:.1f} дБ, пик {peak:.2f}")
print("ИТОГ:", "всё в порядке" if not bad else f"ошибок: {bad}"); sys.exit(bool(bad))
