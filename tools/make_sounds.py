"""Создаёт все звуки игры в sounds/: python3 tools/make_sounds.py (библиотеки не нужны).
Петли считаются по кругу (через FFT), поэтому шва между концом и началом нет."""
import cmath, os, random, wave
from array import array
from math import exp, log2, pi, sin, tanh
R, N = 44100, 65536  # все петли длиной 65536 отсчётов, около 1,5 с
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "sounds")
rng = random.Random(5)
TW = {}

def fft(x):
    n = len(x)
    if n == 1: return x
    if n not in TW: TW[n] = [cmath.exp(-2j * pi * k / n) for k in range(n // 2)]
    a, b = fft(x[::2]), [w * v for w, v in zip(TW[n], fft(x[1::2]))]
    return [p + q for p, q in zip(a, b)] + [p - q for p, q in zip(a, b)]

def ifft(X): return [v.real / len(X) for v in fft([v.conjugate() for v in X])]

def shape(x, curve):
    """Фильтр по кругу: curve(частота) -> усиление."""
    X = fft(x); n = len(x); g = [curve(k * R / n) for k in range(n // 2 + 1)]
    return ifft([v * g[min(k, n - k)] for k, v in enumerate(X)])

def convolve(x, y): return ifft([a * b for a, b in zip(fft(x), fft(y))])
def bump(f, centre, width): return exp(-(log2(max(f, 1) / centre) / width) ** 2)  # width в октавах
def low(f, cut, order=2): return (1 + (f / cut) ** (2 * order)) ** -.5
def noise(n=N): return [rng.gauss(0, 1) for _ in range(n)]
def band(centre, width): return unit(shape(noise(), lambda f: bump(f, centre, width)))
def mix(*parts): return [sum(v) for v in zip(*([a * s for s in x] for a, x in parts))]

def unit(x):
    m = sum(x) / len(x); d = (sum((v - m) ** 2 for v in x) / len(x)) ** .5
    return [(v - m) / d for v in x]

def save(name, x, peak=.8):
    k = peak / max(map(abs, x))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(array("h", [int(v * k * 32767) for v in x]).tobytes())

def fade(x, n):
    for i in range(n): x[-1 - i] *= i / n
    return x

# Голоса моторов. cylinders: цилиндры, bank: разница двух рядов V8 (бульканье крестообразного вала),
# size: размер выхлопа (больше = басовитее), rough: неровность, air: шипение, drive: хрип,
# bright: сколько верхов, whine: свист турбин и компрессора [обороты относительно вала, громкость].
ENGINES = {
    "w1": {},
    "one1": dict(bank=.42, size=1.35, air=.16, drive=1.7, bright=5200, whine=[(23.7, .05)]),
    "p1": dict(size=.86, rough=.16, air=.42, drive=2.6, bright=9000, whine=[(31.3, .09), (33.9, .05)]),
    "revuelto": dict(cylinders=12, size=.72, rough=.12, air=.14, drive=1.0, bright=11000),
    "p72": dict(bank=.55, size=1.12, rough=.3, air=.18, drive=1.4, bright=6000, whine=[(10.6, .2), (21.2, .13), (31.8, .06)]),
    "rx7": dict(cylinders=4, size=.7, rough=.2, air=.3, drive=3.0, bright=8000, whine=[(28.3, .06)]),
    "nsx": dict(cylinders=6, size=.8, rough=.12, air=.16, bright=10000),
    "p930": dict(cylinders=6, size=1.05, rough=.3, air=.4, drive=1.6, bright=5500, whine=[(26.3, .06)]),
    "r34": dict(cylinders=6, size=.95, rough=.16, air=.25, drive=2.0, bright=7500, whine=[(29.7, .08)]),
    "sls": dict(bank=.5, size=1.2, rough=.25, air=.12, drive=2.2),
    "r35": dict(cylinders=6, size=1.1, rough=.2, air=.3, drive=1.9, bright=6000, whine=[(22.1, .07), (24.9, .04)]),
    "mustang": dict(bank=.62, size=1.4, rough=.34, air=.14, drive=1.5, bright=4500),
    "r8": dict(cylinders=10, size=.85, rough=.14, air=.16, drive=1.4, bright=9000),
    "gallardo": dict(cylinders=10, size=.75, rough=.2, air=.2, drive=1.9, bright=10500),
    "countach": dict(cylinders=12, size=.8, rough=.16, air=.16, drive=1.5, bright=9500, whine=[(44.1, .03)]),
    "sesto": dict(cylinders=10, size=.68, rough=.22, air=.24, drive=2.6, bright=11500),
    "b1": dict(cylinders=6, size=.9, rough=.24, air=.36, drive=2.2, bright=7000, whine=[(33.1, .07)]),
    "cc850": dict(bank=.36, size=1.2, rough=.24, air=.2, drive=2.0, bright=5800, whine=[(21.9, .06)]),
    "gemera": dict(cylinders=3, size=1.1, rough=.18, air=.3, drive=2.2, bright=6000, whine=[(19.3, .07), (48.7, .05)]),
    "chiron": dict(cylinders=16, size=1.3, rough=.2, air=.34, drive=1.6, bright=5000, whine=[(18.7, .05), (20.9, .04)]),
}
LAYERS = (("low", 2500), ("mid", 5000), ("high", 8000))

def engine(rpm, cylinders=8, bank=0, size=1, rough=.28, air=.22, drive=1.2, bright=6500, whine=()):
    """Цепочка вспышек в цилиндрах через резонансы выхлопа. Небольшая разница
    между цилиндрами даёт рычание, без неё получается электронный писк."""
    cycles = round(N / R * rpm / 120)  # четырёхтактный цикл: два оборота
    level = [(1 + rough * rng.gauss(0, 1)) * (1 + bank * (1, -1, 1, 1, -1, 1, -1, -1)[k % 8]) for k in range(cylinders)]
    shift = [.035 * rng.gauss(0, 1) for _ in range(cylinders)]
    spikes = [0.0] * N
    for c in range(cycles):
        for k in range(cylinders):
            t = (c + (k + shift[k]) / cylinders) / cycles * N % N
            i = int(t); a = level[k] * (1 + .07 * rng.gauss(0, 1))
            spikes[i] += a * (1 - t + i); spikes[(i + 1) % N] += a * (t - i)
    x = unit(convolve(spikes, [exp(-i / R / .0016) - .55 * exp(-i / R / .006) for i in range(N)]))
    env = convolve([abs(v) for v in spikes], [exp(-i / R / .002) for i in range(N)])
    mean = sum(env) / N
    x = [a + air * h * e / mean for a, h, e in zip(x, band(2600, 1.1), env)]
    x = shape(x, lambda f: (1 - low(f, 45)) * low(f, bright) * (.35 + 1.5 * bump(f, 130 / size, .8) + 1.3 * bump(f, 420 / size, .6) + bump(f, 1150 / size, .5) + .5 * bump(f, 2700 / size, .6)))
    x = unit([tanh(drive * v) for v in unit(x)]) if whine else [tanh(drive * v) for v in unit(x)]
    for order, a in whine:
        turns = round(order * rpm / 60 * N / R); p = rng.uniform(0, 6)
        x = [v + a * 1.4 * sin(2 * pi * turns * i / N + p + .6 * sin(2 * pi * 9 * i / N)) for i, v in enumerate(x)]
    return x

def screech():
    """Визг шин: несколько дрожащих тонов и шорох."""
    x = [0.0] * N
    for f0, a in ((760, 1.0), (1130, .75), (1540, .5), (2280, .25)):
        amp = unit(shape(noise(), lambda f: low(f, 38, 3)))
        base = round(f0 * N / R); wob = [(d, k, rng.uniform(0, 6)) for d, k in ((.55, 7), (.14, 17), (.05, 31))]
        for i in range(N):
            u = 2 * pi * i / N
            x[i] += a * sin(base * u + sum(d * sin(k * u + p) for d, k, p in wob)) * (.35 + abs(amp[i]))
    return mix((1, unit(x)), (.7, band(900, 1.0)))

def hit(size, sec=.7):
    """Удар: глухой толчок, скрежет и звон металла."""
    n = int(R * sec); crunch = band(700, 1.4)
    ring = [(rng.uniform(.3, 1), rng.uniform(380, 4200), rng.uniform(0, 6), rng.uniform(.03, .12) * size) for _ in range(14)]
    x = []
    for i in range(n):
        t = i / R
        v = 1.5 * sin(2 * pi * (62 * t + 1.8 * (1 - exp(-t / .03)))) * exp(-t / (.07 * size)) + .55 * crunch[i] * exp(-t / (.06 * size))
        v += .13 * sum(a * sin(2 * pi * f * t + p) * exp(-t / d) for a, f, p, d in ring)
        x.append(tanh(1.6 * v * min(1, i / 40)))
    return fade(x, 800)

def crash(sec=2.2):
    x = [0.0] * int(R * sec)
    for at, size, v in ((0, 2.2, 1.0), (.16, 1.4, .6), (.42, 1.6, .7), (.8, 1.2, .45), (1.2, 1.0, .3)):
        for i, h in enumerate(hit(size, .9), int(at * R)): x[i] += h * v
    for _ in range(70):  # осколки стекла
        at, a, f = int((.03 + rng.expovariate(1 / .35)) * R), rng.uniform(.03, .1), rng.uniform(3200, 8500)
        for i in range(int(.07 * R)):
            if at + i < len(x): x[at + i] += a * sin(2 * pi * f * i / R) * exp(-i / R / .015)
    return fade(x, 3000)

def nitro_start(sec=.9):
    a, b = band(350, .9), band(1900, .9); x = []
    for i in range(int(R * sec)):
        t = i / R; m = min(1, t / .35)
        x.append((a[i] * (1 - .5 * m) + b[i] * m) * min(1, t / .03) * exp(-max(t - .25, 0) / .2) + 1.6 * sin(2 * pi * 55 * t) * exp(-t / .12))
    return fade(x, 1500)

def short(centre, width, sec, decay, thump=0, freq=95):
    b = band(centre, width)
    return fade([b[i] * exp(-i / R / decay) * min(1, i / 30) + thump * sin(2 * pi * freq * i / R) * exp(-i / R / .03) for i in range(int(R * sec))], 300)

def beep(freq, sec):
    return [(sin(2 * pi * freq * i / R) + .3 * sin(4 * pi * freq * i / R)) * min(1, i / R / .005, (sec - i / R) / .05) for i in range(int(R * sec))]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, rpm in LAYERS: save(f"engine_{name}_w1", engine(rpm), .7)
    save("screech", screech(), .7)
    save("nitro_start", nitro_start())
    save("nitro_loop", [tanh(v) for v in mix((.9, band(170, 1.0)), (.5, band(1300, 1.1)))], .7)
    save("wind", band(420, 1.5), .7)
    save("scrape", [tanh(1.5 * v) for v in mix((1, band(1700, .9)), (.4, band(3900, .4)))], .6)
    for k, size in enumerate((.8, 1.0, 1.25)): save(f"hit_{k}", hit(size))
    save("crash", crash(), .9)
    save("land", short(110, 1.0, .5, .07)); save("pop", short(320, 1.2, .16, .018, 1.2))
    save("beep", beep(520, .18), .5); save("go", beep(1040, .5), .5)
    save("blowoff", fade([v * min(1, i / 500) * exp(-i / R / .09) * (1 + .5 * sin(2 * pi * (34 - 30 * i / R) * i / R)) for i, v in enumerate(band(3100, .7)[:int(R * .45)])], 800), .7)
    for car, voice in ENGINES.items():  # после общих звуков, чтобы те не менялись
        for name, rpm in LAYERS if voice else (): save(f"engine_{name}_{car}", engine(rpm, **voice), .7)
    save("pickup", fade([sum(sin(2 * pi * f * t) * exp(-(t - a) / .09) * min(1, (t - a) / .004) for f, a in ((880, 0), (1320, .07), (1760, .14)) if t > a) for t in (i / R for i in range(int(R * .45)))], 800), .55)
