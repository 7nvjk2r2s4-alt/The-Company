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
@sound("vault", 5, .34)
def vault(i):
    """A coin of his, landing on yours. It isn't a ring any more, it's a pile."""
    x = buf(.26)
    f = (2794, 3136, 2637, 3520, 2349)[i]
    lay(x, 0, coin_ring(f, .11, .8), .55); lay(x, 0, band(noise(int(SR * .012)), 1800, 8000) * np.linspace(1, 0, int(SR * .012)) ** 2, .7)
    for k in range(3): lay(x, .018 + .019 * k + rng.uniform(0, .008), coin_ring(f * rng.uniform(.8, 1.35), .06, .6), .26 - .06 * k)
    lay(x, .002, thud(190, 130, .06, .016), .5)
    return room(x, .2, .08)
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
@sound("sofa", 1, .36)
def sofa(i):
    """A hand down the back of a chair, and something in there. The rest of them ring one by one as he counts: that's sound.earned()."""
    x = buf(1.7)
    lay(x, 0, thud(110, 70, .2, .05), .5); lay(x, .1, scrape(.3, 500, 22), .25); lay(x, .45, scrape(.25, 600, 26), .25)
    lay(x, .60, coin_ring(3492, .3, .8), .30)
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
@sound("tongs", 3, .55)
def tongs(i):
    """Lazy tongs over the wall from next door: five riveted joints running out, and the jaws shutting on a coin."""
    x = buf(.34)
    out = [0, .016, .031, .044, .055, .064][:rng.integers(5, 7)]
    lay(x, 0, ratchet([at * rng.uniform(.95, 1.05) for at in out], 1500 * rng.uniform(.95, 1.05), .005), .42)
    lay(x, .085, iron(640 * rng.uniform(.96, 1.04), .16, .28), .8); lay(x, .085, wood(1100, .04, 3), .5)
    lay(x, .092, coin_ring(2300 * rng.uniform(.95, 1.05), .16, .5), .22)
    return room(x, .2, .12)
@sound("closing_soon", 1, .6)
def closing_soon(i):
    """Ten minutes, ladies and gentlemen. A brass hand bell, two swings of it, coming down the corridor."""
    x = buf(3.4)
    bell = lambda v: modes(1.9, [(1397, 1, .8), (1402.5, .55, .7), (2800, .28, .4), (4120, .42 * v, .2), (4163, .22 * v, .18), (6900, .2 * v, .07), (9800, .1 * v, .03)], .0006)
    for at, g in ((0, .62), (.15, 1), (.62, .7), (.76, .95)):         # there and back, and the arm gets tired
        lay(x, at, bell(g), g * .6)
        lay(x, at, wood(2600, .03, 3), .12 * g)                      # the clapper
    for at in (.07, .69): lay(x, at, swish(.12, 500, 2600), .05)
    return big(x, .5, 1.2)
@sound("cooling", 1, .5)
def cooling(i):
    """The cooling-off period. A kettle that had only just got going, switched off."""
    x = buf(1.7)
    n = int(SR * .62)
    boil = band(noise(n), 120, 900) * (.55 + .45 * wander(n, 24)) * np.linspace(.35, 1, n) ** 1.5
    rest = band(noise(int(SR * 1.0)), 120, 620) * np.exp(-np.arange(int(SR * 1.0)) / (SR * .22))
    lay(x, 0, fade(boil, .12, .01), 2.6); lay(x, .62, rest, 2.2)
    for at in np.sort(rng.beta(2.4, 1.6, 34) * 1.15):                 # bubbles, thick just before the click and sparse after it
        f = rng.uniform(420, 900); t = T(.045)
        lay(x, at, np.sin(2 * np.pi * np.cumsum(f * (1 + 7 * t)) / SR) * np.exp(-t / .012), .6 if at < .62 else .32)
    lay(x, .62, wood(1350, .06, 2.2), 1.3); lay(x, .625, iron(980, .12, .3), .5); lay(x, .665, wood(820, .07, 2.4), .7)
    return room(x, .3, .3)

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

@sound("pen", 4, .3)
def pen(i):
    x = buf(.17)
    for k in range(rng.integers(2, 4)): lay(x, k * .05 + rng.uniform(0, .012), band(scrape(.045, 3600, rng.uniform(210, 330)), 1800, 9500) * 1.2, rng.uniform(.5, 1))
    return room(x, .18, .1)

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
@sound("his_best", 1, .5)
def his_best(i):
    """The thing he's always wanted. He whistles the leap the Company's band has to hire forty people for,
    somebody's piano is open at home, and he can't help doing the next bit as well."""
    x = buf(5.0)
    lay(x, 0, paper(.30, 1.2, 700, 6000), .35)
    line = [(.45, .15, 84, .7), (.64, .15, 84, .75), (.83, .15, 84, .8), (1.04, 1.35, 93, 1), (2.44, .28, 91, .85), (2.78, .24, 89, .8), (3.06, .20, 88, .75), (3.30, 1.30, 89, .9)]
    lay(x, 0, lips(line, 4.9, .06, 91), .85)
    for at, low, chord in ((1.04, 41, (60, 65, 69)), (2.44, 46, (58, 62, 65)), (3.30, 41, (57, 60, 65))):
        lay(x, at, piano(low, 1.4, .5), .5)
        for k, m in enumerate(chord): lay(x, at + .05 + .035 * k, piano(m, 1.3, .45), .36)
    x *= np.clip((4.95 - np.arange(len(x)) / SR) / 1.0, 0, 1)
    return room(x, .45, .3)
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
# What the blacklight finds, before you can read it. It's the only thing you can hear, so it's a present being shaken.
@sound("secret_time", 1, .4)
def secret_time(i):
    """Somebody's pocket watch, held right up to your ear, and a coin gone for every tick of it."""
    x = buf(1.3)
    for k in range(6):
        at = .02 + k * .2
        lay(x, at, iron((2900, 2550)[k % 2], .05, .18), .5); lay(x, at, wood((1500, 1320)[k % 2], .03, 2.4), .6); lay(x, at + .055, iron(4100, .03, .1), .12)
        if k % 2: lay(x, at + .07, coin_ring(3492, .18, .6), .10 + .05 * k)
    return room(x, .2, .15)
@sound("secret_queue", 1, .3)
def secret_queue(i):
    """Please take a number."""
    x = buf(1.4)
    lay(x, .02, ratchet(list(.01 * np.arange(7) ** 1.25), 1400, .004), .4); lay(x, .17, paper(.13, 1.8, 1500, 9000), .8)
    lay(x, .48, modes(.9, [(1568, 1, .30), (1568 * 2.01, .4, .2), (1568 * 2.77, .4, .12), (1568 * 5.1, .2, .05)]), .5); lay(x, .48, wood(620, .05, 2), .3)
    return room(x, .4, .3)
@sound("secret_global", 1, .15)
def secret_global(i):
    """One telephone. Then one further off, and then one in another building altogether."""
    x = buf(1.7)
    for n, (at, a, b, g, dull) in enumerate(((.0, 1175, 1480, .8, 9000), (.28, 1046, 1318, .45, 3200), (.56, 1245, 1568, .25, 1900))):
        y = buf(.9)
        for k in range(12): lay(y, k / 23, modes(.3, [(a if k % 2 else b, 1, .09), ((a if k % 2 else b) * 2.7, .35, .04)]), .5 * (1 - k / 30))
        lay(x, at, band(one_room(y, BANK, .25 + .5 * n, .3), None, dull), g)
    return room(x, .2, .1)
@sound("secret_terms", 1, .5)
def secret_terms(i):
    """A page turned over, a pen put through something, and the page turned back before you've seen."""
    x = buf(1.3)
    lay(x, 0, paper(.26, 1.1, 800, 7000), .7)
    n = int(SR * .2)
    lay(x, .40, band(noise(n) * (.35 + .65 * np.abs(np.sin(np.linspace(0, 70, n)))), 2200, 8000) * np.hanning(n) ** .5, .8); lay(x, .605, wood(900, .04, 2.2), .35)
    lay(x, .76, paper(.2, 1.3, 800, 7000), .8); lay(x, .95, wood(260, .1, 1.6), .5)
    return room(x, .3, .2)
@sound("secret_everything", 1, .34)
def secret_everything(i):
    """A wall of televisions, coming on one after another."""
    x = buf(1.5)
    for k in range(6):
        at = .02 + .15 * k
        n = int(SR * (1.3 - at))
        lay(x, at, wood(210 * (1 + .09 * k), .08, 1.4), .7); lay(x, at, thud(140, 70, .1, .025), .5)
        lay(x, at + .01, band(noise(n), 1400 + 350 * k, 7500) * np.exp(-np.arange(n) / (SR * .16)), .5); lay(x, at + .05, band(noise(n), 1800, 6000) * ramp(np.arange(n) / SR, .05) * np.exp(-np.arange(n) / (SR * .45)), .05)
    return room(x, .25, .15)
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

@sound("whip_round", 2, .5)
def staff_round(i):
    """After you've gone home. Different hands, different coins, one at a time through the gate's slot,
    and Bea humming. It's the only warm thing the building ever does."""
    x = buf(2.9)
    for k, at in enumerate((.02, .34, .52, .97, 1.13, 1.62) if i == 0 else (.02, .22, .62, .83, 1.31, 1.50)):
        f = rng.choice([1980, 2349, 2637, 3136])
        lay(x, at, iron(1050 * rng.uniform(.93, 1.06), .08, .25), .13)
        lay(x, at + .012, coin_ring(f, .24, .6), .42 * rng.uniform(.7, 1))
        lay(x, at + .13 + rng.uniform(0, .03), wood(205 * rng.uniform(.9, 1.1), .12, 1.4), .30)
    t = .55
    for m, d in (((65, .30), (65, .30), (65, .34), (74, .85)) if i == 0 else ((72, .30), (70, .30), (69, .34), (65, .85))):
        lay(x, t, band(clarinet(m, d * .92, .6), None, 1500), .42)
        t += d
    return room(x, .5, .4)
@sound("filled", 1, .66)
def filled(i):
    """They've done it: the last coin, the lock goes, and somebody whistles up the stairs. He goes up on the leap."""
    x = buf(3.4)
    for k, at in enumerate((0, .13, .24)): lay(x, at, coin_ring((2349, 2637, 3136)[k], .3, .8), .45)
    lay(x, .42, iron(311, .4, .7), .6); lay(x, .44, thud(118, 62, .3), .7)
    for k, (m, d) in enumerate(((72, .15), (72, .15), (72, .15), (81, 1.1))): lay(x, .72 + .17 * k, clarinet(m, d, .9), .55)
    lay(x, .72, lips([(.02, .13, 84, .7), (.19, .13, 84, .8), (.36, .13, 84, .85), (.53, 1.05, 93, 1)], 2.0, .12, 78), .8)
    for m in (53, 60, 65, 69): lay(x, 1.23, pluck(m, 1.2), .5); lay(x, 1.23, harmonium(m, 1.0, .7), .5)
    for k in range(5): lay(x, 1.5 + .2 * k, footstep(.9 - .13 * k), .45)
    return big(x, .32, .7)

@sound("settled", 1, .5)
def settled(i):
    """They've all backed off. The drummer stops with one knock on the rim."""
    x = buf(.3)
    lay(x, 0, wood(870, .09, 1.7), 1.0); lay(x, 0, wood(1630, .05, 2.2), .5); lay(x, .001, iron(2500, .05, .12), .15)
    return room(x, .4, .25)

# --- The scratch card ----------------------------------------------------------------------
@sound("scratch", 3, .5)
def scratch(i):
    """The edge of his last coin on foil: three goes, and it's off."""
    x = buf(.95)
    at = .02
    for k in range(4 + i):
        d = rng.uniform(.07, .11) * (1.35 if k == 3 + i else 1)
        n = int(SR * d)
        t = np.arange(n) / n
        grit = band(noise(n) * (1 + 1.6 * (rng.random(n) < .05)), 2100 + 500 * (k % 2), 9500)
        lay(x, at, grit * np.sin(np.pi * t ** .8) * .9, 1.0)
        lay(x, at, band(noise(n), 350, 900) * np.sin(np.pi * t), .30)                     # the card underneath is hollow
        at += d + rng.uniform(.012, .035)
    lay(x, at, swish(.09, 1800, 8000, 1.0), .22)                                           # blow
    return room(x[:int(SR * (at + .16))], .2, .15)
@sound("scratch_card", 1, .5)
def scratch_card(i):
    """Hang on. What's this in the lining?"""
    x = buf(1.35)
    lay(x, 0, scrape(.16, 700, 40), .3); lay(x, .20, paper(.14, 1.6, 1400), .8); lay(x, .36, swish(.1, 1500, 7000), .3)
    lay(x, .50, lips([(.02, .12, 84, .7), (.17, .40, 93, .85)], .7, .15, 141), .75)
    return room(x, .35, .3)
@sound("scratch_same", 1, .2)
def scratch_same(i):
    """Two the same. He stops breathing, and so does the drum: one high note, held, and nothing under it."""
    x = buf(1.6)
    lay(x, 0, celesta(84, 1.2, .8), .8)
    s = strings(96, 1.35, .8, 8)
    lay(x, .05, s * np.linspace(.1, 1, len(s)), .9)
    return big(x, .3, .4)
@sound("scratch_match", 1, .72)
def scratch_match(i):
    """Three bikes. A bicycle bell, a run up the celesta, and he can't whistle it fast enough. All his: no brass anywhere near it."""
    x = buf(2.7)
    for r in range(2):
        for k in range(7): lay(x, .02 + .24 * r + .024 * k, modes(.8, [(2093, 1, .22), (2093 * 1.49, .5, .16), (2093 * 2.7, .4, .09), (2093 * 5.1, .2, .03)]), .20)
    for k, m in enumerate((77, 81, 84, 89, 93, 96, 101)): lay(x, .50 + .065 * k, celesta(m, 1.2, .9), .5)
    lay(x, .55, lips([(.02, .10, 84, .8), (.13, .10, 84, .8), (.24, .10, 84, .85), (.35, .30, 93, 1), (.67, .10, 91, .9), (.78, .60, 89, 1)], 1.7, .1, 142), .9)
    for k, at in enumerate(np.sort(rng.uniform(.5, 1.5, 16))): lay(x, at, coin_ring(rng.choice([2794, 3492, 4186, 5274]), .25, .8), .2)
    for m in (65, 69, 72, 77): lay(x, .90, pluck(m, 1.2), .5)
    return room(x, .4, .35)
@sound("scratch_no", 1, .45)
def scratch_no(i):
    """A cat. He puts it in his pocket, because there might be a second-chance draw."""
    x = buf(1.3)
    lay(x, 0, wood(420, .08, 1.8), .5)
    lay(x, .10, lips([(.02, .20, 81, .7), (.24, .62, 76, .55)], 1.0, .35, 143), .8)
    lay(x, .95, paper(.12, 1.3, 900, 6000), .4)
    return room(x, .4, .3)

# --- The building notices ---------------------------------------------------------------------
@sound("chair", 3, .19)
def chair(i):
    """An empty swivel chair turns to watch him go by."""
    d = (.42, .55, .36)[i]
    x = buf(d + .25)
    t = T(d)
    turn = np.sin(np.pi * t / d) ** .8
    squeak = np.tanh(3.5 * np.sin(2 * np.pi * np.cumsum((410, 365, 455)[i] + 130 * turn + 22 * wander(len(t), 18)) / SR))
    lay(x, 0, band(squeak, 700, 3600) * turn * (.55 + .45 * np.sin(2 * np.pi * 13 * t)), .30)
    lay(x, 0, band(noise(len(t)), 200, 900) * turn, .25); lay(x, d * .96, wood(280, .08, 2), .35)
    return room(x, .45, .25)
@sound("ladder", 2, .24)
def ladder(i):
    """A library ladder on its rail, keeping up."""
    d = (1.15, .85)[i]
    x = buf(d + .3)
    t = T(d)
    roll = ramp(t, .16) * ramp(t[::-1], .22)
    lay(x, 0, band(noise(len(t)), 110, 520) * roll * (.7 + .3 * np.sin(2 * np.pi * 9 * t)), .9)
    lay(x, 0, band(noise(len(t)), 1500, 4000) * roll * np.maximum(0, np.sin(2 * np.pi * 9 * t)) ** 6, .22)
    for k in range(int(d / .13)): lay(x, .05 + .13 * k, iron(620 * rng.uniform(.96, 1.04), .06, .14), .10 * roll[min(len(roll) - 1, int((.05 + .13 * k) * SR))])
    lay(x, d, wood(165, .18, 1.1), .6); lay(x, d + .07, wood(172, .1, 1.6), .2)
    return room(x, .4, .3)
@sound("reels", 1, .17)
def reels(i):
    """Tape reels coming up to speed. They've heard of him."""
    x = buf(1.7)
    t = T(1.6)
    up = 1 - np.exp(-t / .45)
    whirr = np.sin(2 * np.pi * np.cumsum(70 + 165 * up) / SR) + .4 * np.sin(4 * np.pi * np.cumsum(70 + 165 * up) / SR)
    out = ramp(t, .1) * ramp(t[::-1], .5)
    lay(x, 0, wood(700, .06, 2.2), .5)
    lay(x, 0, band(whirr, 100, 1500) * out, .22); lay(x, 0, band(noise(len(t)), 1800, 5200) * out * up * (.6 + .4 * np.sin(2 * np.pi * np.cumsum(3 + 11 * up) / SR)), .35)
    return room(x, .3, .25)
@sound("reels_stop", 1, .34)
def reels_stop(i):
    """All of them at once, dead."""
    x = buf(.6)
    lay(x, 0, iron(480, .16, .35), .7); lay(x, .001, wood(240, .15, 1.3), .9); lay(x, .012, iron(515, .12, .3), .4); lay(x, .03, scrape(.12, 1300, 90), .3)
    return room(x, .4, .25)
@sound("spring_box", 2, .30)
def spring_box(i):
    """The lid goes, and there's a price on a spring."""
    x = buf(1.25)
    lay(x, 0, wood(540, .07, 1.9), .8); lay(x, .01, iron(1300, .06, .2), .3)
    t = T(1.1)
    wob = 11.5 * (1 + .25 * i)
    f = (196 + 30 * i) * (1 + .30 * np.exp(-t / .3) * np.sin(2 * np.pi * wob * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    boing = sum(np.sin(k * ph) / k ** .8 for k in (1, 2, 3, 5, 7))
    lay(x, .035, band(boing, 180, 3800) * np.exp(-t / .26) * ramp(t, .004), .38)
    return room(x, .3, .25)
@sound("heads", 2, .30)
def heads(i):
    """Two hundredweight of founder, turning to look."""
    d = (1.0, .8)[i]
    x = buf(d + .35)
    n = int(SR * d)
    t = np.arange(n) / SR
    grit = np.maximum(0, np.sin(2 * np.pi * np.cumsum(27 * (1 + .35 * wander(n, 7))) / SR)) ** 4
    lay(x, 0, band(noise(n) * (.3 + 1.6 * grit), 70, 700) * ramp(t, .12) * ramp(t[::-1], .1), 1.4)
    lay(x, 0, band(noise(n) * grit, 1200, 3600) * ramp(t, .12) * ramp(t[::-1], .1), .20)
    lay(x, d, thud(82, 44, .3, .08), .9)
    return big(x, .22, .5)

# --- The specimen book ---------------------------------------------------------------------------
@sound("page", 2, .42)
def page(i):
    """A ledger page: heavy paper, one big slow curl, and it lies down."""
    x = buf(.85)
    n = int(SR * .42)
    lay(x, 0, band(noise(n), 350, 4200) * np.sin(np.pi * np.linspace(0, 1, n) ** (1.3 if i == 0 else 1.0)) ** 1.4, .9)
    lay(x, .02, paper(.34, .5, 700, 6500), .45); lay(x, .42, thud(125, 74, .16, .04), .55); lay(x, .42, paper(.10, .8, 500, 3500), .45)
    return room(x, .3, .2)
@sound("corner", 1, .42)
def corner(i):
    """A note slides under four paper corners, and a thumb makes sure."""
    x = buf(.75)
    lay(x, 0, swish(.2, 900, 6000, 1.2), .55)
    for k in range(2): lay(x, .22 + .11 * k, paper(.05, 2.0, 1200, 7000), .5); lay(x, .24 + .11 * k, wood(480 + 40 * k, .05, 2.4), .35)
    lay(x, .50, thud(140, 90, .1, .03), .5)
    return room(x, .3, .2)

# --- Hours, and a Final Demand -----------------------------------------------------------------------

@sound("final_windup", 1, .6)
def final_windup(i):
    """The same spring, but this one is attached to something. .75 seconds, like the other."""
    x = buf(.76)
    lay(x, 0, ratchet(list(.72 * np.linspace(0, 1, 26) ** .72), 900, .009), .8)
    t = T(.74)
    creak = np.sin(2 * np.pi * np.cumsum(92 + 190 * (t / .74) ** 2.4 + 7 * np.sin(2 * np.pi * 19 * t)) / SR)
    lay(x, 0, band(np.tanh(creak * 4), 120, 2200) * (t / .74) ** 1.2, .7)
    lay(x, 0, tuba(29, .70, 1.0) * np.linspace(.2, 1, int(SR * .80)), .8)
    lay(x, 0, tuba(30, .70, .8) * np.linspace(0, 1, int(SR * .80)) ** 2, .7)
    return room(x, .3, .1)
@sound("final_slam", 1, .97)
def final_slam(i):
    """FINAL DEMAND. Every pen on the floor falls over."""
    x = buf(2.0)
    lay(x, 0, thud(170, 33, 1.3, .30), 1.9); lay(x, 0, wood(74, .5, .6), 1.4); lay(x, .001, iron(110, 1.2, 1.6), .5)
    lay(x, .002, band(noise(int(SR * .07)), 150, 5200) * np.linspace(1, 0, int(SR * .07)) ** 2, 1.7)
    lay(x, .05, ratchet([0, .03, .055, .09, .14, .2, .29], 700, .013), .3)
    for k in range(16): lay(x, rng.uniform(.06, .75), coin_ring(rng.uniform(2400, 5200), .2, .7), .10)
    for k in range(3): lay(x, .55 + .16 * k + rng.uniform(0, .05), wood(820 + 90 * k, .06, 2.2), .18)
    lay(x, .16, paper(.6, .8), .2)
    return np.tanh(big(x, .26, 1.0) * .9)
@sound("merger", 1, .74)
def merger(i):
    """Two companies become one: two pens sign, two hands shake, and the chord they'd each been half of."""
    x = buf(3.4)
    for at, f, g in ((0, 3600, .8), (.30, 2900, .9)):
        for k in range(4): lay(x, at + k * .055, band(scrape(.05, f, 260), 1500, 9500), g)
        lay(x, at + .24, wood(900 if at else 1050, .05, 2.2), .25)                            # and a full stop
    n = int(SR * .05)
    lay(x, .74, band(noise(n), 300, 3200) * np.linspace(1, 0, n) ** 2.2, 1.5); lay(x, .74, thud(180, 90, .14, .035), .9)      # palms
    for k in range(3): lay(x, .86 + .11 * k, thud(120, 80, .08, .02), .28)                       # up and down, nobody lets go first
    for m in (53, 57, 60): lay(x, .76, harmonium(m, 1.9, .9), .8)                                 # one of them
    for m in (65, 69, 72, 77): lay(x, 1.02, strings(m, 1.7, 1.0), 1.0)                              # and the other
    lay(x, 1.02, tuba(41, 1.0, 1), .75); lay(x, 1.02, press_hit(1.0), .5); lay(x, 1.02, cymbal(2.0), .28)
    for k, m in enumerate((89, 93, 96, 101, 105)): lay(x, 1.04 + .07 * k, celesta(m, 1.5, .9), .5)
    for at in np.sort(rng.uniform(1.1, 2.2, 14)): lay(x, at, coin_ring(rng.choice([2794, 3492, 4186]), .25, .8), .13)
    return big(x, .36, .8)

# --- Ten little men on the line to the gate -------------------------------------------------------------
def feet(n, f0, f1, dur):
    """Paper feet, hurrying."""
    x = buf(dur + .16)
    for k in range(n):
        at = dur * k / n + rng.uniform(0, .006)
        f = f0 + (f1 - f0) * k / max(1, n - 1)
        lay(x, at, wood(f * rng.uniform(.97, 1.03), .05, 2.6, .8), .6 * (1 if k % 2 else .75))
        lay(x, at, band(noise(int(SR * .018)), 1800, 7000) * np.hanning(int(SR * .018)), .22)
    return room(x, .22, .1)
@sound("nearer", 3, .30)
def nearer(i): return feet((4, 5, 4)[i], (640, 700, 600)[i], (1010, 1100, 960)[i], .24)
@sound("further", 3, .30)
def further(i): return feet((3, 4, 3)[i], (760, 820, 700)[i], (430, 460, 410)[i], .26)

# --- The number generator, the television and the telephone -----------------------
@sound("tube", 4, .45)
def tube(i):
    """One wire figure in a glass tube lights and the rest go out: a relay, and the glass answers."""
    x = buf(.32)
    lay(x, 0, wood(2100 + 90 * i, .03, 3.2), .55); lay(x, .006, iron(1900, .05, .2), .22)
    lay(x, .008, modes(.28, [(2794, 1, .10), (2794 * 2.32, .4, .05), (2794 * 4.1, .15, .03)]), .34)
    n = int(SR * .09)
    lay(x, .004, np.sin(2 * np.pi * 120 * np.arange(n) / SR) * np.hanning(n) * (1 + .6 * noise(n)), .16)
    return room(x, .25, .12)
@sound("ticket", 3, .5)
def ticket(i):
    """A label chattered out of a slot, and cut."""
    x = buf(.5)
    k = [9, 8, 10][i]
    lay(x, 0, ratchet(list(np.arange(k) * .021 + rng.uniform(0, .004, k)), 2300, .004), .55)
    lay(x, 0, paper(.2, .8, 1500, 9000), .35)
    lay(x, k * .021 + .02, wood(760, .05, 2.4), .6); lay(x, k * .021 + .022, band(noise(900), 2500, 9000) * np.linspace(1, 0, 900) ** 2, .5)
    return room(x, .28, .15)
@sound("channel", 3, .42)
def channel(i):
    """The dial on an old set goes round one notch, and there's snow before the picture."""
    x = buf(.42)
    lay(x, 0, wood(560 + 40 * i, .07, 2.0), .9); lay(x, .012, iron(980, .05, .25), .2)
    n = int(SR * .19)
    lay(x, .03, band(noise(n), 1200, 7500) * ramp(np.arange(n) / SR, .01) * np.linspace(1, 0, n) ** 1.6, .55)
    m = int(SR * .2)
    lay(x, .05, np.sin(2 * np.pi * np.cumsum(np.linspace(90, 60, m)) / SR) * np.linspace(1, 0, m) ** 2, .25)
    return room(x, .25, .15)
@sound("phone", 1, .6)
def phone(i):
    """Two gongs and a hammer that can't make up its mind. It rings twice, close together, like the depot's."""
    x = buf(1.5)
    for ring_at in (0, .42):
        for k in range(8):
            f = 1396.9 if k % 2 else 1174.7
            lay(x, ring_at + k * .04, modes(.6, [(f, 1, .16), (f * 2.01, .5, .10), (f * 2.9, .45, .07), (f * 4.3, .2, .03)]), .38 + .04 * rng.uniform(-1, 1))
            lay(x, ring_at + k * .04, wood(1900, .02, 3), .10)
    return room(x, .35, .3)
@sound("nag", 4, .42)
def nag(i):
    """Somebody very reasonable at the other end of a telephone. You can't hear the words, only that there are a lot of them."""
    said = [[(196, .09), (233, .07), (220, .07), (175, .13)], [(220, .06), (220, .06), (262, .10), (196, .10)], [(175, .08), (196, .06), (247, .13)], [(247, .07), (220, .07), (208, .07), (185, .06), (165, .13)]][i]
    x = buf(.62)
    at = 0.0
    for f, d in said:
        n = int(SR * d)
        t = np.arange(n) / SR
        glide = f * (1 + .05 * np.sin(np.pi * t / d))
        buzz = np.sign(np.sin(2 * np.pi * np.cumsum(glide) / SR)) * .4 + np.sin(2 * np.pi * np.cumsum(glide * 3) / SR) * .4
        mouth = rng.choice([700, 900, 1150, 1500])
        lay(x, at, np.tanh(2.5 * (band(buzz, mouth * .8, mouth * 1.3) + .4 * band(buzz, 2100, 2900))) * np.sin(np.pi * np.linspace(0, 1, n)) ** .5, .8)
        at += d + rng.uniform(.005, .025)
    return room(band(x, 450, 3200), .12, .08)
@sound("sit", 1, .5)
def sit(i):
    """A chair pulled in, and the first page turned over."""
    x = buf(.9)
    lay(x, 0, scrape(.24, 700, 48), .7); lay(x, .25, wood(210, .14, 1.4), .8)
    lay(x, .42, paper(.22, .7, 1200, 8000), .6); lay(x, .66, wood(1500, .03, 2.6), .3)
    return room(x, .3, .2)
@sound("signed", 1, .55)
def signed(i):
    """His name, and the stamp that says nobody read it."""
    x = buf(.9)
    n = int(SR * .24)
    lay(x, 0, band(noise(n), 2400, 8000) * (.3 + .7 * np.abs(np.sin(2 * np.pi * 13 * np.arange(n) / SR))) * np.hanning(n), .5)
    lay(x, .3, thud(170, 80, .2, .05), 1.0); lay(x, .3, wood(260, .14), .8); lay(x, .38, iron(1100, .08, .3), .12)
    return room(x, .3, .25)

# --- The nine newer traps, and what it's like to lose everything at once -----------
@sound("shutter", 1, .62)
def shutter(i):
    """A flash bulb the size of a grapefruit: the shutter, the pop, and the whine while it gets its breath back."""
    x = buf(1.1)
    lay(x, 0, ratchet([0, .035], 2300, .004), .5)
    n = int(SR * .16)
    lay(x, .045, band(noise(n), 500, 9000) * np.exp(-np.arange(n) / SR / .022), 1.3); lay(x, .045, thud(320, 120, .16, .03), .7)
    lay(x, .07, modes(.3, [(3100, .5, .05), (4720, .4, .04), (6900, .2, .03)]), .22)
    m = int(SR * .75)
    t = np.arange(m) / SR
    lay(x, .28, np.sin(2 * np.pi * np.cumsum(1700 + 2900 * (t / .75) ** .7) / SR) * ramp(t, .1) * np.linspace(1, 0, m) ** 1.2, .05)
    for k in range(5): lay(x, .34 + k * .045, paper(.03, 1, 2000, 9000), .28)          # the ticket
    return room(x, .3, .25)
@sound("levy", 1, .62)
def levy(i):
    """The pan goes down with everything he's paid in it, and a good heavy stamp."""
    x = buf(1.2)
    lay(x, 0, scrape(.10, 1500, 90), .3)
    for k in range(7): lay(x, .05 + k * .026 + rng.uniform(0, .01), coin_ring(rng.uniform(1900, 2700), .22, .8), .30 - k * .02)
    lay(x, .10, iron(392, .8, 1.1), .34); lay(x, .33, iron(349, .6, .8), .16)
    lay(x, .46, thud(150, 62, .3, .08), 1.1); lay(x, .46, wood(230, .2, 1.0), .8); lay(x, .47, iron(820, .12, .3), .18)
    return room(x, .35, .35)
@sound("revolve", 1, .55)
def revolve(i):
    """Four rubber edges go past, each a little slower, and the post wants oiling."""
    x = buf(1.35)
    at = 0.0
    for k, d in enumerate((.13, .15, .19, .25, .34)):
        n = int(SR * (d + .06))
        lay(x, at, band(noise(n), 260, 2600 - 300 * k) * np.hanning(n) ** 1.4, .95 - .14 * k)
        lay(x, at + d * .5, wood(150 - 8 * k, .09, 2.2), .45 - .06 * k)
        at += d
    n = int(SR * .5)
    t = np.arange(n) / SR
    lay(x, .30, np.sin(2 * np.pi * np.cumsum(880 + 70 * np.sin(2 * np.pi * 3.2 * t)) / SR) * np.hanning(n) * (1 + .6 * np.sin(2 * np.pi * 38 * t)), .045)
    return room(x, .35, .3)
@sound("lapse", 1, .5)
def lapse(i):
    """The glass goes over, the sand starts again, and a small bell says you're late."""
    x = buf(1.5)
    lay(x, 0, wood(420, .12, 1.6), .5)
    n = int(SR * .8)
    lay(x, .1, band(noise(n), 3200, 10000) * np.hanning(n) * (1 + .5 * wander(n, 30)), .30)
    lay(x, .50, wood(300, .14, 1.4), .75); lay(x, .50, iron(700, .1, .3), .14)
    for k, f in enumerate((1396.9, 1174.7)): lay(x, .56 + k * .17, modes(.8, [(f, 1, .26), (f * 2.02, .45, .14), (f * 2.95, .35, .09), (f * 5.1, .12, .04)]), .34)
    return room(x, .35, .4)
@sound("punch_in", 1, .45)
def punch_in(i):
    """A latch. You're here until it says you're not."""
    x = buf(.55)
    lay(x, 0, iron(520, .16, .4), .5); lay(x, .008, wood(190, .14, 1.3), .9); lay(x, .10, ratchet([0, .05, .10], 1500, .006), .35)
    return room(x, .3, .2)
@sound("punch", 1, .6)
def punch(i):
    """Card in, lever down, and the bell. Everybody in the building knows that bell."""
    x = buf(1.6)
    lay(x, 0, paper(.06, .8, 1500, 8000), .4); lay(x, .07, ratchet([0, .02, .04], 1300, .006), .4)
    lay(x, .13, thud(210, 90, .18, .045), 1.0); lay(x, .13, iron(640, .2, .5), .45); lay(x, .135, wood(310, .12, 1.4), .7)
    for k in range(2): lay(x, .26 + k * .11, modes(1.1, [(1046.5, 1, .42), (1046.5 * 2.01, .6, .22), (1046.5 * 2.78, .5, .16), (1046.5 * 4.4, .22, .07)]), .42 - .08 * k)
    return room(x, .35, .4)
@sound("drawer", 1, .6)
def drawer(i):
    """A steel drawer on its runners, out as far as it goes, and last month's paper."""
    x = buf(1.35)
    n = int(SR * .17)
    lay(x, 0, band(noise(n), 300, 3000) * np.linspace(.2, 1, n) ** 1.5 * (1 + .5 * np.sin(2 * np.pi * 95 * np.arange(n) / SR)), .6)
    lay(x, .16, iron(262, .5, .9), .55); lay(x, .16, thud(140, 70, .2, .05), .9); lay(x, .165, iron(930, .2, .5), .2)
    for k in range(3): lay(x, .24 + k * .09, paper(.16, 1.2, 900, 9000), .7 - .12 * k)
    lay(x, .95, scrape(.14, 600, 60), .25); lay(x, 1.10, iron(300, .2, .5), .25); lay(x, 1.10, wood(170, .12, 1.5), .5)
    return room(x, .32, .3)
@sound("compute", 1, .5)
def compute(i):
    """Forty relays think about him, and then one of them knows."""
    x = buf(1.2)
    times = np.sort(rng.beta(1.0, 1.7, 30) * .44)
    lay(x, 0, ratchet(list(times), 2100, .004), .55)
    n = int(SR * .5)
    lay(x, 0, np.sin(2 * np.pi * np.cumsum(np.linspace(70, 128, n)) / SR) * np.linspace(0, 1, n) ** 1.5 * .5, .5)
    lay(x, .47, thud(190, 70, .25, .06), 1.0); lay(x, .47, iron(349.2, .5, .7), .4)
    for f, g in ((698.5, .22), (1046.5, .15), (1108.7, .10)): lay(x, .49, modes(.6, [(f, 1, .18), (f * 2, .3, .08), (f * 3, .15, .04)]), g)
    return room(x, .32, .35)
@sound("sale", 1, .5)
def sale(i):
    """The bell on a shop door, and a drawer full of somebody else's change."""
    x = buf(1.4)
    for k, (f, at) in enumerate(((2093.0, 0), (2637.0, .07), (2093.0, .19), (3136.0, .25))): lay(x, at, modes(.7, [(f, 1, .20), (f * 1.51, .35, .10), (f * 2.74, .3, .06)]), .26 - .03 * k)
    lay(x, .62, ratchet([0, .03, .06], 1700, .006), .4); lay(x, .72, wood(240, .16, 1.2), .8)
    lay(x, .72, modes(.6, [(1568, 1, .2), (3140, .4, .1), (4700, .2, .05)]), .22)
    for k in range(4): lay(x, .76 + k * .035, coin_ring(rng.uniform(2000, 2700), .2, .7), .2)
    return room(x, .32, .35)
@sound("sign_here", 1, .55)
def sign_here(i):
    """A pen that does all the signing, then a key turned twice."""
    x = buf(1.6)
    at = .02
    for d, g in ((.20, .8), (.13, .6), (.26, .9)):
        n = int(SR * d)
        lay(x, at, band(noise(n), 2600, 8500) * (.25 + .75 * np.abs(np.sin(2 * np.pi * 15 * np.arange(n) / SR + at * 9))) * np.hanning(n), g * .6)
        at += d + .05
    lay(x, .92, thud(160, 75, .2, .05), .8); lay(x, .92, wood(240, .14, 1.3), .6)
    for k in range(2): lay(x, 1.10 + k * .16, iron(980 - 160 * k, .14, .35), .30); lay(x, 1.105 + k * .16, wood(520, .06, 2.2), .6)
    return room(x, .3, .3)
@sound("stress", 1, .7)
def stress(i):
    """Two heartbeats, a wire pulled too tight, and then it isn't there any more."""
    x = buf(2.3)
    for at, g in ((0, 1.0), (.17, .7), (.62, 1.0), (.79, .7), (1.18, .9), (1.33, .6)): lay(x, at, thud(88, 44, .28, .07), g * 1.1)
    n = int(SR * 1.5)
    t = np.arange(n) / SR
    bend = 1 + .05 * (t / 1.5) ** 2 + .006 * np.sin(2 * np.pi * 7 * t) * (t / 1.5)
    for f, g in ((1046.5, .5), (1108.7, .45), (1567.9, .22)): lay(x, .05, np.sin(2 * np.pi * np.cumsum(f * bend) / SR) * (t / 1.5) ** 1.8 * np.clip((1.5 - t) / .03, 0, 1), g * .12)
    lay(x, .05, band(noise(n), 2500, 7000) * (t / 1.5) ** 3, .10)
    lay(x, 1.56, wood(150, .2, 1.0), .9); lay(x, 1.56, thud(120, 50, .4, .10), .9)
    return room(x, .4, .45)
