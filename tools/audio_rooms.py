"""What each floor sounds like when nothing is happening: 32 seconds of somebody else's working day,
heard through a wall. Kept very quiet, and with no
clocks or tunes in it, because they'd argue with the waltz. You notice it when it stops."""
import numpy as np
from audio_kit import *

LONG = 32.0
def bare(): return np.zeros((2, int(SR * LONG)))
def hiss(lo, hi, level, sway=.2):
    """Moving air. Built in the frequency domain, so the loop has no seam."""
    n = int(SR * LONG)
    fr = np.fft.rfftfreq(n, 1 / SR)
    shape = 1 / (1 + (lo / np.maximum(fr, 1)) ** 4) / (1 + (fr / hi) ** 4) / np.sqrt(np.maximum(fr, 30))
    t = np.arange(n) / SR
    out = []
    for ch in range(2):
        x = np.fft.irfft(shape * np.exp(1j * rng.uniform(0, 2 * np.pi, len(fr))) * len(fr), n)
        out.append(x / np.abs(x).max() * (1 + sway * np.sin(2 * np.pi * 2 * t / LONG + 2 * ch)))
    return np.array(out) * level
def tone(f, level, parts=((1, 1), (2, .4), (3, .2))):
    f = round(f * LONG) / LONG                     # a whole number of cycles in the loop
    t = np.arange(int(SR * LONG)) / SR
    return level * sum(a * np.stack([np.sin(2 * np.pi * f * k * t + k), np.sin(2 * np.pi * f * k * t + k + .6)]) for k, a in parts)
def voices(level, crowd=5):
    """People talking two rooms away: you get the tune of it and none of the words."""
    x = bare()
    for p in range(crowd):
        base, pan = rng.uniform(95, 210), rng.uniform(-.8, .8)
        at = rng.uniform(0, 6)
        while at < LONG - 1:
            for s in range(rng.integers(3, 9)):
                d = rng.uniform(.10, .24)
                t = T(d)
                f = base * (1 + .16 * np.sin(2 * np.pi * rng.uniform(1, 3) * t + rng.uniform(0, 6)) - .10 * s / 8)
                ph = 2 * np.pi * np.cumsum(f) / SR
                form = rng.uniform(350, 750)
                v = sum(np.exp(-((base * k - form) / 190) ** 2) * np.sin(k * ph) for k in range(1, 9))
                put(x, at, v * np.sin(np.pi * t / d) ** .7, level * rng.uniform(.5, 1), pan)
                at += d + rng.uniform(.0, .07)
            at += rng.uniform(1.2, 6)
    return x
def far(x, room, wet, dull): return loop_room(np.stack([band(np.concatenate([c, c]), None, dull)[len(c):] for c in x]), room, wet)

def office():
    x = bare()
    for desk in range(3):
        at, pan = rng.uniform(0, 4), (-.7, .1, .8)[desk]
        while at < LONG - 2.5:
            for k in range(rng.integers(6, 22)):
                put(x, at, wood(rng.uniform(900, 1300), .05, 2.2, 1.2), rng.uniform(.12, .3), pan)
                at += rng.choice([.09, .11, .14, .22]) * rng.uniform(.9, 1.1)
            if rng.random() < .5: put(x, at + .1, modes(.9, [(2350, 1, .25), (6300, .3, .06)]), .16, pan); put(x, at + .35, ratchet(list(np.linspace(0, .22, 9)), 900), .14, pan)
            at += rng.uniform(3, 9)
    for ring in range(2):
        for k in range(18): put(x, 11.5 + ring * 1.6 + k / 21, modes(.4, [(1318 if k % 2 else 1568, 1, .12), (3900, .3, .05)]), .07, -.5)
    return far(x + voices(.05, 5), OFFICE, 1.1, 1900) + hiss(60, 420, .035)
def archive():
    x = bare()
    for at in (3.1, 9.7, 17.2, 26.4): put(x, at, paper(rng.uniform(.4, .8), .7, 800, 5000), .22, rng.uniform(-.8, .8))
    for at in (6.3, 21.5): put(x, at, iron(210, .5, .7), .22, -.6); put(x, at, wood(105, .4), .4, -.6)
    for k in range(5):
        t = T(.32)
        put(x, 12.6 + k * .62, np.sin(2 * np.pi * np.cumsum(1050 + 130 * np.sin(np.pi * t / .32)) / SR) * np.sin(np.pi * t / .32) ** 2, .035, .7 - .25 * k)
    return far(x, BANK, 1.7, 1700) + hiss(40, 260, .03)
def server_room():
    x = bare()
    at = 0
    while at < LONG - .5:
        put(x, at, ratchet(list(np.cumsum(rng.uniform(.02, .07, rng.integers(1, 7)))), 2300, .003), .10, rng.uniform(-.9, .9))
        at += rng.uniform(.3, 1.9)
    for at in (5.2, 13.9, 24.6):
        t = T(1.1)
        put(x, at, band(noise(len(t)), 900, 2600) * np.sin(np.pi * t / 1.1) * (.6 + .4 * np.sin(2 * np.pi * 17 * t)), .12, rng.uniform(-.7, .7))
    return far(x, OFFICE, .8, 4200) + hiss(180, 1500, .05, .08) + tone(100, .012, ((1, 1), (2, .8), (3, .3), (4, .4), (6, .2))) + tone(148.5, .006)
def showroom():
    x = bare()
    for at in (7.6, 22.3): put(x, at, celesta(81, 1.5), .10, -.7); put(x, at + .42, celesta(77, 1.8), .10, -.7)      # the lift, in the waltz's key
    s = np.stack([band(np.concatenate([c, c]), 500, 2400)[len(c):] for c in x])
    return loop_room(s, BANK, 1.0) + far(voices(.05, 7), BANK, 1.3, 1500) + hiss(70, 500, .03) + tone(58, .012)
def executive():
    x = bare()
    for at in (9.4, 9.62, 23.1): put(x, at, modes(.5, [(3150, 1, .12), (5230, .6, .08), (7900, .3, .04)]), .06, .7)        # ice, in somebody's glass
    n = int(SR * LONG)
    for at in rng.uniform(0, LONG - 1, 90): put(x, at, band(noise(int(SR * rng.uniform(.004, .02))), 700, 5000), rng.exponential(.10), .55)
    put(x, 17.0, wood(88, .5, .7), .35, .1)
    return far(x, OFFICE, .9, 2400) + hiss(30, 180, .035)

ROOMS = {"room_1": office, "room_2": archive, "room_3": server_room, "room_4": showroom, "room_5": executive}
