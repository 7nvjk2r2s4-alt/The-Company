"""Makes every sound in the prototype. Run: python3 tools/make_audio.py (needs numpy)."""
import wave, os
import numpy as np
SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(4)
T = lambda d: np.arange(int(SR * d)) / SR
def env(t, a, d): return np.minimum(t / max(a, 1e-4), 1) * np.exp(-t / d)
def noise(t): return rng.uniform(-1, 1, len(t))
def lp(x, f):
    a = 1 - np.exp(-2 * np.pi * f / SR); y = np.empty_like(x); s = 0.0
    for i, v in enumerate(x): s += a * (v - s); y[i] = s
    return y
def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def save(name, x, peak=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    n = min(len(x) // 2, 200)
    if not name.startswith("loop"): x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
s = lambda f, t: np.sin(2 * np.pi * f * t)
os.makedirs(OUT, exist_ok=True)

t = T(.45); save("coin", env(t, .001, .09) * (s(1568, t) + .6 * s(2349, t) + .3 * s(4186, t)) + env(t - .04, .001, .1) * (t > .04) * s(2093, t) * .7, .6)
t = T(.09); save("tick", env(t, .001, .015) * (s(3100, t) + .5 * s(4700, t)), .35)
t = T(.75); save("windup", np.minimum(t / .1, 1) * (np.sign(sweep(90 + 260 * (t / .75) ** 2)) * .25 + .5 * sweep(180 + 520 * (t / .75) ** 2)) * (1 - .4 * (np.sin(2 * np.pi * 14 * t) > 0)), .38)
t = T(.6); save("slam", env(t, .001, .11) * sweep(150 * np.exp(-t * 14) + 42) * 1.6 + env(t, .001, .03) * lp(noise(t), 2600) * 1.5 + env(t, .001, .12) * (s(311, t) + s(467, t)) * .12, .95)
t = T(.22); save("zap", env(t, .002, .06) * np.sign(sweep(900 - 2600 * t)) * .5 + env(t, .001, .03) * noise(t) * .4, .4)
t = T(.5); save("wake", env(t, .02, .2) * sweep(260 + 500 * t) * (1 + .5 * s(24, t)), .4)
t = T(.5); save("paper", lp(noise(t), 5200) * np.abs(s(9, t)) * env(t, .02, .22), .4)
t = T(.3); save("whoosh", lp(noise(t), 1800) * np.sin(np.pi * t / .3) ** 2, .6)
t = T(.5); save("umbrella", env(t, .002, .05) * lp(noise(t), 3000) + env(t, .02, .16) * (s(523, t) + s(784, t)) * .5, .5)
t = T(.6); save("shatter", env(t, .001, .16) * noise(t) * .5 + sum(env(t - d, .001, .06) * (t > d) * s(f, t) for d, f in [(0, 2900), (.05, 3700), (.1, 2300), (.16, 4100)]) * .35, .6)
t = T(.55); save("strike", sum(env(t - d, .004, .06) * (t > d) * (np.sign(s(392, t)) * .4 + s(588, t)) for d in (0, .16, .32)), .45)
t = T(.5); save("strike_broken", env(t, .003, .2) * np.sign(sweep(420 - 500 * t)) * .5, .4)
t = T(.4); save("hustle", sum(env(t - d, .001, .012) * (t > d) * lp(noise(t), 4200) for d in (0, .07, .12, .21, .27, .33)), .5)
t = T(.55); save("door", env(t, .002, .07) * sweep(110 * np.exp(-t * 6) + 60) + env(t - .1, .001, .1) * (t > .1) * lp(noise(t), 1500) * .8, .7)
t = T(.2); save("pay", env(t, .001, .03) * (s(880, t) + .5 * s(1320, t)) + env(t - .05, .001, .025) * (t > .05) * s(220, t), .55)
t = T(.5); save("heart", env(t, .004, .07) * sweep(62 * np.exp(-t * 3) + 34) + .7 * env(t - .19, .004, .07) * (t > .19) * sweep(58 * np.exp(-t * 3) + 34), .95)
t = T(.12); save("click", env(t, .001, .012) * (s(1200, t) + .4 * noise(t)), .35)
t = T(.3); save("place", env(t, .001, .05) * sweep(260 * np.exp(-t * 8) + 90) + env(t, .001, .012) * noise(t) * .5, .6)
def tune(seq, d, dur, tone=1.0):
    t = T(dur); x = np.zeros_like(t)
    for at, f in seq:
        u = t - at; x += (u > 0) * env(np.maximum(u, 0), .008, d) * (s(f, u) + .35 * s(2 * f, u) * tone + .12 * s(3 * f, u) * tone)
    return x
save("held", tune([(0, 392), (.13, 494), (.26, 587), (.42, 784), (.42, 494), (.42, 988)], .42, 1.7), .6)
save("lost", tune([(0, 440), (.2, 415), (.4, 370), (.65, 294), (.65, 220), (.65, 147)], .5, 1.9, .5), .6)

# Two eight-second loops in step with each other: one always on, one for close calls.
D = 8.0; t = T(D); base = np.zeros_like(t); tens = np.zeros_like(t)
def add(buf, at, x):
    i = int(at * SR); n = len(x); idx = (np.arange(n) + i) % len(buf); np.add.at(buf, idx, x)
roots = [55.0, 55.0, 65.41, 48.99]
for bar in range(4):
    r = roots[bar]; b = T(2.6)
    pad = np.sin(np.pi * np.minimum(b / 2.6, 1)) ** 1.2
    for f, g in ((r * 2, .35), (r * 3, .22), (r * 4.757 if bar != 2 else r * 5.04, .12)):
        add(base, bar * 2, pad * g * (s(f, b) + s(f * 1.004, b)))
    for k in range(8):
        u = T(.24); add(base, bar * 2 + k * .25, env(u, .004, .07) * s(r, u) * (.75 if k % 2 == 0 else .35))
        v = T(.05); add(base, bar * 2 + k * .25, env(v, .001, .008) * noise(v) * .06)
    for k in range(16):
        u = T(.14); f = r * [8, 12, 9.514, 12][k % 4]
        add(tens, bar * 2 + k * .125, env(u, .002, .04) * (np.sign(s(f, u)) * .25 + s(f, u) * .5))
    for k in range(4):
        u = T(.3); add(tens, bar * 2 + k * .5, env(u, .002, .06) * sweep(120 * np.exp(-u * 20) + 44) * 1.4)
save("loop_base", base, .5); save("loop_tension", tens, .5)

# The reveal: rarer power-ups get a longer, brighter sound.
def shine(dur, seed):
    r = np.random.default_rng(seed); t = T(dur); x = np.zeros_like(t)
    for at in np.sort(r.uniform(.1, dur * .75, int(dur * 22))):
        u = np.maximum(t - at, 0); x += (t > at) * env(u, .001, .07) * s(r.choice([2093, 2637, 3136, 3951, 4186]), u) * .12
    return x
t = T(.05); save("reel", env(t, .001, .008) * (s(1700, t) + .5 * noise(t)), .3)
save("rare", tune([(0, 659), (.08, 988)], .22, .8), .5)
save("epic", tune([(0, 523), (.09, 784), (.18, 1047), (.18, 1319)], .4, 1.5) + shine(1.5, 1), .6)
save("legendary", tune([(0, 392), (.12, 523), (.24, 659), (.36, 784), (.5, 1047), (.5, 1319), (.5, 1568), (.5, 262), (.95, 1175), (1.1, 1397), (1.25, 1568), (1.25, 2093), (1.25, 523)], .75, 3.4) + shine(3.4, 2) * 1.6, .85)

print(len(os.listdir(OUT)), "files")
