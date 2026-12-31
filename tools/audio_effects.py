"""Every one-off sound, built from the thing that would make it: a coin on a counter, a rubber stamp
on a desk, a press, a telephone, a man's shoes. The ones with a pitch are in F, like the waltz."""
import numpy as np
from audio_kit import *
from audio_score import footstep, press_hit, press_feed, cymbal, snare

S = {}
def sound(name, takes=1, peak=.7):
    def keep(fn):
        for i in range(takes): S[name if i == 0 else f"{name}_{i + 1}"] = (fn, i, peak)
        return fn
    return keep
def room(x, wet=.35, tail=.35): return one_room(x, OFFICE, wet, tail)
def big(x, wet=.35, tail=1.4): return one_room(x, BANK, wet, tail)
def buf(d): return np.zeros(int(SR * d))
def swish(d, lo, hi, shape=2.0):
    n = int(SR * d)
    return band(noise(n), lo, hi) * np.sin(np.pi * np.linspace(0, 1, n)) ** shape
def scrape(d, f=900, rate=60):
    """Something heavy dragged: it sticks and slips."""
    n = int(SR * d)
    t = np.arange(n) / SR
    grab = np.maximum(0, np.sin(2 * np.pi * np.cumsum(rate * (1 + .3 * wander(n, 9))) / SR)) ** 5
    return band(noise(n) * (.25 + grab), f * .5, f * 3.2) * ramp(t, .04) * ramp(t[::-1], .06)

# --- Money -------------------------------------------------------------------
@sound("coin", 6, .55)
def coin(i):
    x = buf(.5)
    lay(x, 0, coin_ring(3492, .4), 1)
    lay(x, rng.uniform(.035, .075), coin_ring(3492 * rng.choice([1.26, 1.5, 1.335]), .3, .7), rng.uniform(.25, .5))
    if i % 2: lay(x, rng.uniform(.09, .14), coin_ring(3492 * 1.5, .2, .5), .16)
    lay(x, 0, wood(520, .08, 2), .22)
    return room(x, .22)
@sound("pay", 4, .6)
def pay(i):
    """A coin through the gate's brass slot, and it rings a note. Fed fast enough, the gate plays
    the waltz: sound.gd pitches each coin to the next beat of the tune. Recorded at C."""
    x = buf(.55)
    lay(x, 0, iron(1240 * rng.uniform(.98, 1.02), .10, .3), .16)
    lay(x, .004, celesta(84, .5, 1), 1.0); lay(x, .004, celesta(96, .4, .5), .4)
    lay(x, .012, coin_ring(4186, .16, 1.1), .20)
    lay(x, .055 + rng.uniform(0, .015), coin_ring(rng.choice([3136, 4186, 5274]), .14, .6), .10)
    lay(x, .06, wood(300, .1, 1.8), .16)
    return room(x, .3, .25)
@sound("till", 1, .6)
def till(i):
    """Drawer out, bell."""
    x = buf(1.3)
    lay(x, 0, ratchet([0, .022, .041], 1500), .5)
    lay(x, .05, modes(1.2, [(1397, 1, .42), (1397 * 2.01, .5, .3), (1397 * 2.74, .5, .2), (1397 * 5.2, .3, .08)]), .42)
    lay(x, .07, swish(.12, 300, 2500), .6)
    lay(x, .17, wood(140, .25), .9)
    for k in range(6): lay(x, .175 + rng.uniform(0, .07), coin_ring(rng.uniform(2500, 5200), .15, .6), .13)
    return room(x, .4)
@sound("gate_open", 1, .8)
def gate_open(i):
    x = buf(2.2)
    lay(x, 0, iron(311, .5, .8), .7); lay(x, .02, thud(120, 60, .3), .8)
    lay(x, .16, ratchet(list(np.cumsum(np.linspace(.075, .03, 18))), 1250), .4)
    lay(x, .18, scrape(.95, 420, 34), .55)
    for k, m in enumerate((77, 81, 84, 89)): lay(x, .2 + k * .11, celesta(m, 1.5), .35)
    lay(x, 1.18, thud(110, 48, .5, .16), 1.0); lay(x, 1.18, iron(233, .8, 1.1), .5)
    return big(x, .3)

# --- The Company's tools -------------------------------------------------------
@sound("windup", 1, .42)
def windup(i):
    """A spring being wound, faster and tighter: .75 seconds, then it has to land."""
    x = buf(.76)
    lay(x, 0, ratchet(list(.72 * np.linspace(0, 1, 18) ** .8), 1350), .8)
    t = T(.74)
    creak = np.sin(2 * np.pi * np.cumsum(150 + 210 * (t / .74) ** 2.2 + 9 * np.sin(2 * np.pi * 23 * t)) / SR)
    lay(x, 0, band(np.tanh(creak * 3), 250, 2600) * (t / .74) ** 1.5, .6)
    return room(x, .3, .1)
@sound("slam", 1, .97)
def slam(i):
    """A rubber stamp the size of a desk, on a desk."""
    x = buf(1.1)
    lay(x, 0, thud(190, 41, .8, .17), 1.7)
    lay(x, 0, wood(96, .4, .7), 1.3); lay(x, .001, wood(212, .25, 1), .8)
    lay(x, .002, band(noise(int(SR * .05)), 200, 5000) * np.linspace(1, 0, int(SR * .05)) ** 2, 1.5)
    lay(x, .045, ratchet([0, .031, .052, .088, .12], 760, .012), .30)                 # the drawers jump
    for k in range(5): lay(x, rng.uniform(.06, .22), coin_ring(rng.uniform(2600, 5000), .15, .6), .09)
    lay(x, .16, paper(.4, .7), .16)
    return np.tanh(big(x, .22, .9) * .9)
@sound("zap", 3, .5)
def zap(i):
    """The Debt Collector's stapler."""
    x = buf(.2)
    lay(x, 0, iron(880 * rng.uniform(.95, 1.05), .1, .22), .5); lay(x, .001, wood(430, .08, 1.7), .8)
    lay(x, .038, iron(1900 * rng.uniform(.95, 1.05), .08, .2), .5); lay(x, .038, band(noise(300), 2500), .4)
    return room(x, .25, .2)
@sound("wake", 1, .4)
def wake(i):
    """One ring of a desk telephone. It's for you."""
    t = T(.62)
    hits = np.arange(0, .56, 1 / 21.)
    x = buf(1.25)
    for k, at in enumerate(hits): lay(x, at, modes(.5, [(f, a, d) for f, a, d in (((1568, 1, .16), (4180, .5, .07), (7900, .2, .03)) if k % 2 else ((1318, 1, .16), (3600, .5, .07), (6900, .2, .03)))]), .4 * rng.uniform(.85, 1.1))
    lay(x, 0, wood(260, .1), .2)
    return room(x, .4)
@sound("paper", 2, .42)
def sheets(i):
    x = buf(.75)
    lay(x, 0, paper(.32, 1.2), .8); lay(x, .24, paper(.26, 1.5, 1300), .7); lay(x, .47, wood(340, .08, 2, .5), .35)
    return room(x, .3, .2)
@sound("strike_broken", 1, .6)
def strike_broken(i):
    """The machines start again."""
    x = buf(1.0)
    lay(x, 0, iron(415, .3, .6), .7); lay(x, 0, thud(120, 62, .3), .9)
    lay(x, .16, ratchet(list(.62 * np.linspace(0, 1, 13) ** .7), 980), .5)
    for k in range(3): lay(x, .2 + .19 * k, press_feed(), .7)
    return room(x, .35)

# --- What he does --------------------------------------------------------------
@sound("step", 6, .5)
def step(i): return room(footstep(rng.uniform(.85, 1)), .3, .15)
def lips(line, total, old=.15, seed=31): return whistle(line, total, old, seed)
@sound("look", 3, .32)
def look(i):
    """He stops at a fork: hm?"""
    a, b = ((84, 89), (86, 91), (81, 88))[i]
    return room(lips([(.03, .13, a, .7), (.17, .24, b, .9)], .5, .15, 31 + i), .45)
@sound("whoosh", 1, .6)
def dash(i):
    x = buf(.5)
    lay(x, 0, footstep(1.3), .8); lay(x, .02, swish(.26, 350, 2600, 1.4), 1.0); lay(x, .04, swish(.2, 2500, 8000, 2), .25)
    lay(x, .25, scrape(.12, 1500, 130), .45); lay(x, .27, footstep(1.1), .6)
    return room(x, .25, .2)
@sound("umbrella", 1, .55)
def umbrella(i):
    x = buf(.6)
    lay(x, 0, ratchet([0, .02], 2100), .5)
    lay(x, .045, swish(.12, 160, 1500, 1.2), 1.5); lay(x, .11, thud(170, 95, .2, .05), 1.0)
    lay(x, .115, band(noise(int(SR * .05)), 500, 4500) * np.linspace(1, 0, int(SR * .05)) ** 2, .8); lay(x, .13, ratchet([0, .018, .03], 3000), .22)
    return room(x, .3, .2)
@sound("shatter", 1, .65)
def shatter(i):
    """Eight umbrella ribs and the cloth."""
    x = buf(.9)
    lay(x, 0, thud(160, 80, .2, .05), .8)
    for at in np.sort(rng.uniform(0, .22, 8)): lay(x, at, iron(rng.uniform(900, 2300), .2, .35), .35)
    n = int(SR * .3)
    lay(x, .04, band(noise(n) * (rng.random(n) < .12), 1200, 9000) * np.linspace(1, 0, n), 2.4)
    lay(x, .42, wood(610, .1, 1.5), .35); lay(x, .52, wood(560, .1, 1.5), .2)
    return room(x, .35)
@sound("strike", 1, .5)
def strike(i):
    """A works whistle at the end of a shift."""
    t = T(.95)
    x = np.zeros_like(t)
    env = ramp(t, .07) * ramp(t[::-1], .22)
    for f in (349, 440, 523):
        ph = 2 * np.pi * np.cumsum(f * (1 - .10 * np.exp(-t / .05) - .06 * np.clip((t - .72) / .2, 0, 1) + .002 * wander(len(t), 9))) / SR
        x += np.sin(ph) + .35 * np.sin(2 * ph) + .12 * np.sin(3 * ph)
    return big((x * .4 + band(noise(len(t)), 600, 6000) * .22) * env, .3, .9)
@sound("hustle", 1, .5)
def hustle(i):
    """Odd jobs: a hammer, a nail, and a coin for it."""
    x = buf(1.0)
    for at, g in ((0, .8), (.16, .9), (.30, .7), (.62, 1)): lay(x, at, iron(1480 * (1 + .03 * at), .1, .25), .5 * g); lay(x, at, wood(260 + 40 * at, .12), .9 * g)
    lay(x, .80, coin_ring(3492, .2), .4)
    return room(x, .3)
@sound("door", 2, .7)
def door(i):
    x = buf(.95)
    lay(x, 0, iron(520, .15, .4), .5); lay(x, .01, wood(170, .2), .8)
    t = T(.4)
    hinge = np.tanh(4 * np.sin(2 * np.pi * np.cumsum(68 + 40 * np.sin(np.pi * t / .4) + 14 * wander(len(t), 14)) / SR))
    lay(x, .1, band(hinge, 380, 2400) * np.sin(np.pi * t / .4), .20 if i == 0 else .12)
    lay(x, .52, wood(98, .35, .8), 1.4); lay(x, .52, thud(130, 58, .3, .08), .9); lay(x, .55, iron(690, .1, .3), .25)
    return big(x, .18, .6)
@sound("heart", 1, .68)
def heart(i):
    x = buf(.62)
    for at, g, f in ((0, 1, 52), (.17, .72, 60)):
        lay(x, at, thud(f * 2.1, f, .3, .075), 1.3 * g); lay(x, at, band(noise(int(SR * .05)), None, 160) * np.hanning(int(SR * .05)), 3 * g)
    return band(np.tanh(x * 1.2), None, 420)

# --- His day ---------------------------------------------------------------------
@sound("chat", 1, .42)
def chat(i):
    """He asks Bea about her hip. He whistles, she's a clarinet, and it's a real answer."""
    x = buf(3.6)
    lay(x, 0, lips([(.02, .12, 84, .7), (.16, .10, 82, .7), (.28, .22, 89, .9)], .7, .15, 91), .8)
    at = .72
    for m, d in ((62, .13), (65, .11), (64, .16), (60, .22), (0, .16), (62, .10), (63, .10), (65, .12), (67, .20), (62, .13), (58, .34)):
        if m: lay(x, at, clarinet(m, d * .85, rng.uniform(.75, 1)), .85)
        at += d
    lay(x, at + .12, lips([(.02, .14, 82, .7), (.17, .34, 77, .8)], .7, .15, 92), .8)
    return room(x, .4, .3)
@sound("sofa", 1, .5)
def sofa(i):
    """A hand down the back of a chair."""
    x = buf(1.7)
    lay(x, 0, thud(110, 70, .2, .05), .5); lay(x, .1, scrape(.3, 500, 22), .25); lay(x, .45, scrape(.25, 600, 26), .25)
    for k, at in enumerate((.62, .80, 1.02, 1.1)): lay(x, at, coin_ring(3492 * (1, 1.12, 1.26, 1.5)[k], .3, .8), .5)
    return room(x, .3, .25)
@sound("snack", 1, .45)
def snack(i):
    x = buf(1.9)
    lay(x, 0, iron(420, .12, .4), .5); lay(x, .16, wood(140, .2), .7)                     # the machine drops it
    lay(x, .42, paper(.3, 3.0, 2500, 12000), .8); lay(x, .74, thud(300, 160, .08, .02), .5)
    for at in (1.0, 1.22, 1.41, 1.66): lay(x, at, paper(.09, 6, 900, 5200), .75 * rng.uniform(.7, 1))
    return room(x, .3, .2)
@sound("pocket", 2, .42)
def pocket(i):
    """One coin gets away, rolls, and lies down."""
    x = buf(1.3)
    lay(x, 0, coin_ring(3136, .3), .8); lay(x, .13, coin_ring(3160, .2), .4)
    t = 0.24
    gap = .075 + .01 * i
    while gap > .012:
        lay(x, t, coin_ring(3200 * rng.uniform(.98, 1.02), .09, .6), .30 * (gap / .08) + .06)
        t += gap
        gap *= .88
    return room(x, .3, .2)
@sound("knack", 1, .7)
def knack(i):
    """The door that sticks: lift, shoulder, in."""
    x = buf(.8)
    lay(x, 0, iron(560, .12, .3), .5); lay(x, .12, wood(180, .15), .5); lay(x, .30, thud(140, 62, .3, .08), 1.2); lay(x, .30, wood(125, .3, .8), 1.0); lay(x, .33, iron(720, .1, .3), .2)
    return room(x, .35, .3)
@sound("nap", 1, .42)
def nap(i):
    """A chair takes his weight. Two breaths with a whistle in them."""
    x = buf(3.6)
    t = T(.35)
    lay(x, 0, band(np.tanh(4 * np.sin(2 * np.pi * np.cumsum(88 + 26 * np.sin(np.pi * t / .35) + 9 * wander(len(t), 12)) / SR)), 260, 1500) * np.sin(np.pi * t / .35), .35)
    lay(x, .3, thud(100, 62, .25, .07), .7)
    for at in (.75, 2.15):
        n = int(SR * .55)
        lay(x, at, band(noise(n), 250, 1300) * np.hanning(n), .35)
        lay(x, at + .62, lips([(.02, .55, 79, .5)], .7, .9, 93), .5)
    return room(x, .4, .3)
@sound("whip", 1, .55)
def whip_round(i):
    """Everybody puts something in the tin."""
    x = buf(2.2)
    for k, at in enumerate((0, .21, .37, .66, .79, .88, 1.16, 1.33)):
        lay(x, at, modes(.25, [(690, 1, .05), (1530, .6, .035), (2890, .3, .02)]), .32); lay(x, at, coin_ring(rng.choice([2794, 3136, 3492, 4186]), .25, .9), .5)
    lay(x, 1.6, thud(130, 80, .15, .04), .5); lay(x, 1.6, wood(260, .12), .4)
    return room(x, .35, .3)
@sound("notice", 1, .45)
def notice(i):
    x = buf(.7)
    lay(x, 0, paper(.2, .9), .6); lay(x, .22, wood(660, .1, 1.5), .9); lay(x, .36, wood(630, .1, 1.5), .7)
    return room(x, .4, .3)

@sound("queue", 1, .6)
def queue(i):
    """A bell on a counter. Next, please. A turnstile, and the front door again."""
    x = buf(2.2)
    lay(x, 0, wood(700, .06, 2), .5)
    lay(x, .004, modes(1.6, [(2217, 1, .5), (2217 * 2.74, .5, .22), (2217 * 5.3, .25, .08)]), .55)
    lay(x, .55, ratchet([0, .05, .10, .16], 1050, .01), .55); lay(x, .72, iron(330, .3, .6), .6); lay(x, .72, thud(120, 60, .3), .8)
    return room(x, .4, .4)
@sound("returned", 1, .6)
def returned(i):
    """RETURN TO SENDER, twice, because the first one didn't take."""
    x = buf(1.2)
    lay(x, 0, paper(.18, 1.0), .4)
    for at, g in ((.24, .7), (.52, 1)): lay(x, at, wood(230, .2), g); lay(x, at, thud(120, 70, .2, .05), g); lay(x, at + .05, wood(420, .08, 2), .2)
    lay(x, .8, swish(.2, 900, 6500, 1.2), .4)
    return room(x, .4, .3)

# --- The desk: buttons, traps, ghosts, letters -----------------------------------
@sound("click", 1, .4)
def click(i):
    x = buf(.12)
    lay(x, 0, wood(1250, .05, 2.4), .7); lay(x, .034, wood(980, .05, 2.6), .4)
    return room(x, .2, .12)
@sound("tick", 3, .32)
def tick(i): return room(np.concatenate([wood(1700 * rng.uniform(.96, 1.04), .05, 2.6), buf(.02)]), .2, .1)
@sound("tray", 4, .5)
def tray(i):
    """His wages shift on the tray, once for every step he takes."""
    x = buf(.42)
    lay(x, 0, wood(240 + 12 * i, .07, 2.2), .18)
    for k in range(int(rng.integers(4, 7))):
        at = abs(rng.normal(.02, .035)) + k * .011
        lay(x, at, coin_ring(rng.choice([2489, 2794, 3322, 3729, 4186]) * rng.uniform(.985, 1.015), .16, .5), rng.uniform(.12, .34))
    return room(x, .3, .15)
@sound("sign", 2, .6)
def sign(i):
    """The arm on the landing sign swings round on a dry pin and knocks against its stop."""
    x = buf(1.05)
    d = .34 if i == 0 else .28
    t = T(d)
    turn = np.sin(np.pi * t / d)
    creak = np.tanh(5 * np.sin(2 * np.pi * np.cumsum(92 + 55 * turn + 18 * wander(len(t), 22)) / SR))
    lay(x, 0, band(creak, 600, 3200) * turn ** .7, .22)
    lay(x, d, wood(330, .16, 1.3), 1.1); lay(x, d, wood(128, .2, 1.0), .8); lay(x, d + .11, wood(345, .1, 1.8), .35); lay(x, d + .18, wood(350, .08, 2.0), .14)
    return big(x, .22, .5)
@sound("retire", 1, .75)
def retire(i):
    """The clock they give you. It draws breath, and strikes once."""
    x = buf(4.2)
    n = int(SR * .5)
    lay(x, 0, wood(900, .04, 2.5), .5)
    lay(x, .04, band(noise(n), 700, 2600) * np.linspace(.15, 1, n) * (.6 + .4 * np.sin(2 * np.pi * 31 * np.arange(n) / SR)), .3)
    f = 349.23
    bell = modes(3.4, [(f, 1.0, 1.25), (f * 2.0, .62, .9), (f * 2.41, .34, .6), (f * 3.0, .3, .5), (f * 4.52, .18, .25), (f * 5.9, .1, .14), (f / 2, .5, 1.5)])
    lay(x, .58, bell, 1.0); lay(x, .58, wood(520, .05, 2), .35)
    return big(x, .35, .9)
@sound("reel", 1, .3)
def reel(i):
    x = buf(.09)
    lay(x, 0, press_feed(), .5); lay(x, 0, ratchet([0], 1500), .5)
    return x
@sound("place", 1, .65)
def place(i):
    x = buf(.4)
    lay(x, 0, thud(150, 74, .25, .05), 1.2); lay(x, 0, wood(205, .2), .9); lay(x, .055, wood(188, .15), .35); lay(x, .012, iron(840, .15, .3), .18)
    return room(x, .3, .25)
@sound("ghost", 4, .42)
def ghost(i):
    """A small rubber X on lino."""
    x = buf(.16)
    lay(x, 0, wood((330, 294, 349, 311)[i], .1, 1.6), 1.0); lay(x, .001, band(noise(500), 600, 4200) * np.linspace(1, 0, 500) ** 2, .5); lay(x, .05, band(noise(700), 1200, 5000) * np.hanning(700), .16)
    return room(x, .3, .15)
@sound("year", 1, .5)
def year(i):
    """The date stamp turning over by one."""
    x = buf(.9)
    lay(x, 0, ratchet([0, .018], 1150, .009), .5); lay(x, .004, wood(392, .12, 1.4), .7)
    lay(x, .012, modes(.8, [(698.5, 1, .22), (698.5 * 2.76, .35, .09), (698.5 * 5.4, .15, .04)]), .42)
    return room(x, .35, .3)
@sound("year_pop", 1, .75)
def year_pop(i):
    """The whole count undone: the numbers spin back and one coin drops."""
    x = buf(1.7)
    lay(x, 0, thud(150, 70, .3), .7)
    lay(x, .02, ratchet(list(.55 * np.linspace(0, 1, 24) ** .75), 1500), .5)
    for k, m in enumerate((89, 86, 82, 79, 77, 74, 70, 65)): lay(x, .02 + k * .062, celesta(m, .6), .30)
    lay(x, .75, coin_ring(1750, .4), .4); lay(x, .98, coin_ring(1780, .3), .22); lay(x, 1.10, coin_ring(1800, .3), .13); lay(x, 1.17, coin_ring(1810, .25), .08)
    return room(x, .4)
@sound("pen", 4, .3)
def pen(i):
    x = buf(.17)
    for k in range(rng.integers(2, 4)): lay(x, k * .05 + rng.uniform(0, .012), band(scrape(.045, 3600, rng.uniform(210, 330)), 1800, 9500) * 1.2, rng.uniform(.5, 1))
    return room(x, .18, .1)
@sound("envelope_pin", 1, .55)
def envelope_pin(i):
    x = buf(.6)
    lay(x, 0, paper(.16, 1.2), .5); lay(x, .17, wood(610, .1, 1.5), .9); lay(x, .17, iron(2600, .06, .15), .25); lay(x, .24, paper(.1, .8), .2)
    return room(x, .4, .3)
@sound("letter_open", 1, .5)
def letter_open(i):
    x = buf(1.35)
    n = int(SR * .34)
    lay(x, 0, band(noise(n) * (rng.random(n) < .2), 1500, 8000) * np.linspace(.4, 1, n), 1.7)         # a thumb under the flap
    lay(x, .5, paper(.3, 1.1), .8); lay(x, .86, paper(.2, 1.3, 1200), .55)
    return room(x, .4, .3)

@sound("lock", 1, .65)
def lock(i):
    """A padlock, and the chain it's on."""
    x = buf(.7)
    for k in range(7): lay(x, .015 + .024 * k + rng.uniform(0, .012), iron(rng.uniform(1700, 2900), .08, .25), .22)
    lay(x, .27, iron(740, .2, .5), .8); lay(x, .275, wood(210, .2), .8); lay(x, .30, iron(2150, .07, .2), .4)
    return room(x, .35, .3)
@sound("badge", 2, .45)
def badge(i):
    """A ticket punch, and somebody's three coins."""
    x = buf(.45)
    lay(x, 0, iron(1120, .07, .2), .5); lay(x, .001, wood(520, .07, 2), .7); lay(x, .055, iron(1650, .06, .18), .35)
    for k in range(3): lay(x, .11 + .055 * k + rng.uniform(0, .01), coin_ring(3492 * (1, 1.12, 1.26)[k], .16, .7), .34)
    return room(x, .25, .2)
@sound("gift", 1, .55)
def gift(i):
    """Tissue paper, and he can't help himself."""
    x = buf(1.4)
    lay(x, 0, paper(.34, 1.8, 1500), .6); lay(x, .3, wood(480, .08, 1.8), .4)
    lay(x, .36, lips([(.02, .10, 89, .8), (.13, .10, 91, .8), (.25, .42, 93, 1)], .8, .1, 63), .7)
    return room(x, .35, .3)
@sound("given", 1, .5)
def given(i):
    """Somebody hands him something. Brown paper, and two notes from the tune."""
    x = buf(1.0)
    lay(x, 0, paper(.22, 1.0, 700, 6000), .55); lay(x, .16, wood(300, .1, 1.5), .5)
    lay(x, .22, lips([(.02, .13, 84, .8), (.17, .42, 93, .9)], .75, .1, 57), .55)
    return room(x, .4, .3)
@sound("keep", 1, .7)
def keep_note(i):
    """Yours: counted, stamped and put in the drawer."""
    x = buf(1.0)
    lay(x, 0, press_hit(.8), .55); lay(x, .02, celesta(84, .8, .7), .4)
    lay(x, .15, swish(.16, 900, 6000, 1.2), .4); lay(x, .30, wood(150, .22), .9); lay(x, .30, celesta(89, 1, .9), .6); lay(x, .31, iron(900, .1, .3), .15)
    return room(x, .35, .35)

# --- The press ---------------------------------------------------------------------
@sound("press_ready", 1, .5)
def press_ready(i):
    """The plate goes up on its chain. You wait."""
    x = buf(.5)
    lay(x, 0, ratchet(list(np.linspace(0, .33, 8)), 820, .012), .6)
    lay(x, 0, scrape(.36, 380, 46), .3); lay(x, .37, iron(196, .12, .4), .6)
    return room(x, .25, .1)
@sound("press_1", 2, .8)
def press_1(i): return big(np.pad(press_hit(1), (0, 4000)), .25, .7)
@sound("press_2", 1, .9)
def press_2(i):
    x = buf(1.2)
    lay(x, 0, press_hit(1.2), 1.1); lay(x, 0, thud(105, 41, .9, .24), .9); lay(x, .002, iron(131, 1.0, 1.4), .45)
    lay(x, .02, celesta(72, 1.4), .30); lay(x, .02, celesta(84, 1.4), .22)
    return big(x, .32, 1.0)
@sound("press_3", 1, .97)
def press_3(i):
    x = buf(1.8)
    lay(x, 0, press_hit(1.3), 1.2); lay(x, 0, thud(98, 36, 1.4, .36), 1.4); lay(x, .002, iron(98, 1.6, 2.2), .6)
    lay(x, .05, ratchet([0, .04, .07, .13, .16, .24], 640, .014), .25)
    for m in (60, 72, 79, 84): lay(x, .02, celesta(m, 1.8), .30)
    return np.tanh(big(x, .4, 1.4) * .85)
@sound("note_slide", 1, .32)
def note_slide(i):
    x = buf(.42)
    lay(x, 0, band(swish(.24, 1100, 7500, 1.0), 900), 1.0); lay(x, .22, wood(420, .08, 2), .35); lay(x, .2, paper(.1, .8), .25)
    return room(x, .25, .2)
@sound("spoiled", 1, .7)
def spoiled(i):
    """Jammed: rollers slip, ink, a crumpled note, the bin."""
    x = buf(1.7)
    lay(x, 0, press_hit(.9), .8)
    lay(x, .1, scrape(.42, 700, 27), .8); lay(x, .12, tuba(41, .30, 1), .35); lay(x, .44, tuba(40, .42, 1), .38)
    lay(x, .62, paper(.42, 2.4, 700), 1.5); lay(x, 1.2, iron(300, .35, .6), .4); lay(x, 1.2, wood(150, .2), .5)
    return room(x, .35)
@sound("lamp_dim", 1, .6)
def lamp_dim(i):
    """A big switch, and everything that was humming stops."""
    x = buf(1.2)
    lay(x, 0, iron(262, .3, .5), .9); lay(x, 0, thud(140, 55, .5, .12), 1.2); lay(x, .02, wood(180, .2), .6)
    t = T(.9)
    f = 120 * np.exp(-t * 2.4) + 20
    lay(x, .03, band(np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / SR)), 60, 900) * np.exp(-t / .3), .35)
    return big(x, .4, 1.3)
@sound("lamp_click", 1, .3)
def lamp_click(i):
    x = buf(.2)
    lay(x, 0, wood(1450, .06, 2), .9); lay(x, .028, iron(2700, .06, .15), .4)
    return big(x, .35, 1.0)
@sound("uv_hum", 1, .42)
def uv_hum(i):
    """The tube catches on the third try. Under it, very quietly: one, two, three. The gold lands
    3.55 seconds in, where the fourth beat would be (press.gd times its lamp to match)."""
    n = int(SR * 3.6)
    t = np.arange(n) / SR
    lit = np.clip((t > .12) * (t < .17) + (t > .34) * (t < .43) + ramp(t - .62, .25) * (t > .62), 0, 1)
    lit = np.convolve(lit, np.ones(200) / 200, "same")
    hum = sum(a * np.sin(2 * np.pi * 120 * k * t + k) for k, a in ((1, .7), (2, .5), (3, .22), (4, .28), (6, .14), (9, .08), (13, .05)))
    x = band(hum, 90) * lit * .30 + band(noise(n), 5000, 11000) * lit * .05
    for at in (.12, .34, .62): lay(x, at, modes(.12, [(3400, 1, .02), (5100, .6, .014)]), .30)
    air = strings(77, 2.2, .9, 9) + strings(84, 2.2, .8, 7)
    lay(x, 1.35, air * np.linspace(0, 1, len(air)) ** 1.6, .5)
    for k, at in enumerate((1.57, 2.23, 2.89)): lay(x, at, celesta(84, 1.2, .5 + .2 * k), .5 + .16 * k); lay(x, at, celesta(72, 1.2, .5 + .2 * k), .3)
    return big(x * np.clip((3.55 - t) / .05, 0, 1), .4, 1.2)

# --- When it's good ------------------------------------------------------------------
@sound("rare", 1, .55)
def rare(i):
    x = buf(1.5)
    for at, m, g in ((0, 84, .7), (.11, 93, 1)): lay(x, at, celesta(m, 1.4), g); lay(x, at, celesta(m - 12, 1.4), .5 * g)
    lay(x, .11, pluck(65, .8), .6)
    return big(x, .35, .8)
@sound("epic", 1, .7)
def epic(i):
    """One, two, three, and the leap."""
    x = buf(3.0)
    for k in range(3): lay(x, k * .14, celesta(84, 1.0, .7), .7); lay(x, k * .14, pluck(72, .4), .7)
    for m in (53, 60, 65, 69, 77): lay(x, .42, strings(m, 1.6, 1.0), 1.1)
    for k, m in enumerate((93, 89, 96, 101)): lay(x, .42 + k * .07, celesta(m, 1.8), .7 - .1 * k)
    lay(x, .42, tuba(41, .7, 1), .7); lay(x, .42, cymbal(1.8), .35)
    return big(x, .4, .8)
@sound("legendary", 1, .78)
def legendary(i):
    """The leap the tune has been promising, with the whole band on it. The third chord is the sad
    one from bar 12, so that it lands somewhere better when it comes home."""
    x = buf(9.0)
    lay(x, 0, press_hit(1.4), 1.0); lay(x, 0, thud(90, 38, 1.4, .4), 1.2); lay(x, 0, cymbal(3), .7)
    plan = [(0, 41, (60, 65, 69), 81), (1.5, 46, (62, 65, 70), 86), (3.0, 46, (61, 65, 70), 85), (4.5, 41, (60, 65, 69), 84), (5.25, 41, (65, 69, 72), 89)]
    for n, (at, low, chord, top) in enumerate(plan):
        d = (plan[n + 1][0] if n < 4 else 8.4) - at
        lay(x, at, tuba(low, d * .95, 1), .75); lay(x, at, thud(88, 50, .7, .25), .7)
        for m in chord: lay(x, at, strings(m, d, 1), .9); lay(x, at, strings(m + 12, d, 1), .75); lay(x, at, harmonium(m, d, .8), .4)
        for m, g in ((top, 1.3), (top - 12, 1.0), (top + 12, .45)): lay(x, at, strings(m, d, 1), g)
        run = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[0] + 24, chord[1] + 24, chord[2] + 24]
        for k in range(int(d / .125)): lay(x, at + k * .125 + rng.normal(0, .005), celesta(run[k % 6] + (12 if k % 12 > 5 else 0), 1.3, rng.uniform(.55, .9)), .34)
        lay(x, at, celesta(top + 12, 2.4), .9); lay(x, at, celesta(top, 2.4), .7)
        if n: lay(x, at, snare(.8), .3)
    for at in rng.beta(1.5, 3.0, 70) * 6.5 + .15: lay(x, at, coin_ring(rng.choice([2794, 3136, 3520, 4186, 4699, 5588]), .3, .8), rng.uniform(.05, .17))
    lay(x, 5.25, cymbal(3), .6)
    n = len(x)
    x *= np.clip((8.95 - np.arange(n) / SR) / 2.2, 0, 1) ** 1.3
    return np.tanh(big(x, .38, .6) * .42)
@sound("held", 1, .8)
def held(i):
    """Caught: the tune is finished for him, low, and the till rings."""
    x = buf(2.6)
    lay(x, 0, press_hit(1.1), 1)
    for k, (at, low, chord) in enumerate(((.02, 36, (58, 60, 64)), (.42, 41, (57, 60, 65)))):
        for m in chord: lay(x, at, harmonium(m, .34 if k == 0 else 1.0, .8), .9); lay(x, at, pluck(m + 12, .5), .5)
        lay(x, at, tuba(low, .3 if k == 0 else .8, 1), 1.0); lay(x, at, bass(low, 1), .7)
    lay(x, .84, till(0), .55)
    return room(x, .4)
@sound("lost", 1, .7)
def lost(i):
    """He's through. He whistles the bit you've been waiting for."""
    x = buf(3.0)
    for k in range(6): lay(x, .1 + k * .19, footstep(1 - k * .12), .5)
    lay(x, .2, lips([(.02, .14, 84, .7), (.22, .14, 84, .8), (.42, .14, 84, .85), (.62, 1.15, 93, 1)], 2.2, .1, 77), 1.2)
    for m in (53, 60, 65): lay(x, .82, pluck(m, 1.0), .5); lay(x, .82, strings(m + 12, 1.1, .7), .5)
    return big(x, .35, .8)
