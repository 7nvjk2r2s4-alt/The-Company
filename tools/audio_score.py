"""The Company Waltz: 32 bars in F and a 32-bar trio in B flat, 96 seconds, in parts that run side by side.

The tune counts. Three repeated notes, like coins put down one, two, three, and then a leap. The
Company's band plays under it and the subject whistles over it. Bar 12 borrows a chord from the
minor, which is the one moment the tune seems to know what it's for. The trio turns the idea round: the
long notes come first and the counting comes after.
"""
import numpy as np
from audio_kit import *

BEAT, BARS = .5, 64
BAR = BEAT * 3
LENGTH = BAR * BARS
ROLL = 7.5                                  # seconds of drum roll, joined end to end
# (beats, midi note) for each bar; None is a breath
TUNE = [
    [(1, 72), (1, 72), (1, 72)], [(2, 81), (1, 79)], [(2, 77), (1, 76)], [(3, 74)],
    [(1, 74), (1, 74), (1, 74)], [(2, 82), (1, 81)], [(2, 79), (1, 77)], [(2.5, 76), (.5, None)],
    [(1, 72), (1, 72), (1, 72)], [(2, 84), (1, 81)], [(2, 82), (1, 86)], [(2, 85), (1, 82)],
    [(2, 81), (1, 84)], [(1, 82), (1, 79), (1, 76)], [(3, 77)], [(3, None)],
    [(3, 81)], [(2, 77), (1, 74)], [(3, 79)], [(2, 82), (1, 79)],
    [(1, 76), (1, 77), (1, 79)], [(3, 82)], [(3, 81)], [(2, 79), (1, 76)],
    [(1, 74), (1, 74), (1, 74)], [(2, 81), (1, 79)], [(2, 77), (1, 74)], [(2, 73), (1, 77)],
    [(2, 72), (1, 77)], [(2, 81), (1, 79)], [(1, 82), (1, 79), (1, 76)], [(2, 79), (1, None)],
    # the trio
    [(3, 74)], [(2, 77), (1, 74)], [(3, 79)], [(2, 82), (1, 79)],
    [(1, 81), (1, 81), (1, 81)], [(2, 81), (1, 79)], [(3, 77)], [(2, 77), (1, None)],
    [(3, 74)], [(2, 79), (1, 77)], [(3, 75)], [(2, 79), (1, 75)],
    [(1, 72), (1, 72), (1, 72)], [(2, 81), (1, 77)], [(3, 82)], [(2, 82), (1, None)],
    [(3, 84)], [(2, 81), (1, 78)], [(3, 82)], [(2, 79), (1, 74)],
    [(3, 78)], [(2, 82), (1, 78)], [(3, 77)], [(2, 74), (1, 77)],
    [(1, 79), (1, 79), (1, 79)], [(2, 82), (1, 79)], [(2, 77), (1, 82)], [(3, 86)],
    [(2, 82), (1, 79)], [(1, 76), (1, 77), (1, 79)], [(2, 82), (1, 79)], [(2, 76), (1, None)],
]
# bass note, then the chord above it
CHORDS = [
    (41, (57, 60, 65)), (45, (57, 60, 65)), (38, (57, 62, 65)), (46, (58, 62, 65)),
    (43, (58, 62, 67)), (43, (58, 62, 67)), (36, (58, 64, 67)), (36, (58, 60, 64)),
    (41, (57, 60, 65)), (39, (57, 60, 63)), (46, (58, 62, 65)), (46, (58, 61, 65)),
    (36, (57, 60, 65)), (36, (58, 60, 64)), (41, (57, 60, 65)), (36, (58, 60, 64)),
    (38, (57, 62, 65)), (45, (57, 62, 65)), (43, (58, 62, 67)), (46, (58, 62, 64)),
    (36, (58, 60, 64)), (40, (58, 60, 67)), (41, (57, 60, 65)), (45, (57, 61, 67)),
    (38, (57, 62, 65)), (36, (57, 62, 65)), (46, (58, 62, 65)), (46, (58, 61, 65)),
    (36, (57, 60, 65)), (47, (59, 62, 65)), (36, (58, 60, 64)), (36, (58, 60, 64)),
    (46, (58, 62, 65)), (41, (58, 62, 65)), (39, (58, 63, 67)), (43, (58, 63, 67)),
    (41, (57, 60, 63)), (36, (57, 60, 63)), (46, (58, 62, 65)), (41, (58, 62, 65)),
    (43, (58, 62, 67)), (46, (58, 62, 67)), (36, (60, 63, 67)), (39, (60, 63, 67)),
    (41, (57, 60, 63)), (45, (57, 60, 63)), (46, (58, 62, 65)), (41, (58, 62, 65)),
    (38, (57, 60, 66)), (42, (57, 60, 62)), (43, (58, 62, 67)), (46, (58, 62, 67)),
    (39, (58, 63, 66)), (42, (58, 63, 66)), (41, (58, 62, 65)), (46, (58, 62, 65)),
    (39, (58, 63, 67)), (40, (58, 61, 67)), (41, (58, 62, 65)), (38, (58, 62, 65)),
    (43, (58, 62, 67)), (36, (58, 60, 64)), (40, (58, 60, 67)), (36, (58, 60, 64)),
]
WALK = [(3, 45), (7, 38), (15, 40), (23, 37), (31, 45), (35, 40), (47, 37), (59, 42), (63, 40)]          # a passing bass note on beat 3
REPLY = {3: (77, 74, 70, 74), 7: (70, 72, 74, 76), 15: (72, 76, 79, 82), 21: (79, 76, 72, 70), 31: (76, 72, 70, 67),
         39: (65, 70, 74, 77), 47: (77, 74, 70, 65), 59: (74, 77, 82, 77), 63: (67, 70, 72, 76)}
LINE = [69, 72, 69, 65, 70, 74, 70, 67, 69, 75, 74, 73, 72, 70, 69, 67, 65, 69, 70, 74, 72, 70, 72, 73, 69, 65, 70, 73, 72, 71, 70, 67,
        65, 62, 67, 63, 63, 60, 62, 65, 67, 62, 63, 67, 65, 69, 70, 65, 66, 69, 70, 67, 66, 63, 65, 62, 67, 64, 65, 65, 67, 70, 67, 64]
LISTENS = ((16, 24), (32, 40))            # bars where he stops whistling and the band has the tune
blank = lambda: np.zeros((2, int(SR * LENGTH)))
late = lambda s=.007: rng.normal(0, s)
def at_beat(bar, beat): return bar * BAR + beat * BEAT - (.028 if beat == 1 else 0)     # the second beat comes a hair early, as in Vienna

def tune(bars, beat=BEAT, up=0, start=0):
    """The melody as (start, length, note, how hard)."""
    out = []
    for i, b in enumerate(bars):
        x = 0
        for beats, m in TUNE[b]:
            counted = len(TUNE[b]) == 3 and TUNE[b][0][1] == TUNE[b][2][1]
            if m is not None: out.append((start + (i * 3 + x) * beat, beats * beat * (.62 if counted else .985), m + up, .8 if counted else 1.0))
            x += beats
    return out

def harmonium_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        for k, m in enumerate(chord): put(x, i * BAR + late(.012), harmonium(m, BAR * .97, .8), .5, (-.3, 0, .3)[k])
        put(x, i * BAR + late(), harmonium(low + 12, BAR * .97, .8), .5, -.1)
    for a, b in LISTENS:
        for at, d, m, v in tune(range(a, b), start=a * BAR): put(x, at + late(), harmonium(m, d, v), .95, .15)
    return loop_room(x, BANK, .30)

def pizzicato_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        put(x, at_beat(i, 0) + late(), bass(low, 1.3, rng.uniform(.9, 1.05)), .95, -.05)
        for beat in (1, 2):
            if i in REPLY and beat == 2 or (i, beat) == (15, 1): continue
            v = rng.uniform(.75, 1) * (1 if beat == 1 else .82)
            for k, m in enumerate(chord): put(x, at_beat(i, beat) + k * .006 + late(.006), pluck(m + (12 if m < 60 else 0), .5, v), .42, (.45, .25, .55)[k])
    for bar, m in WALK: put(x, at_beat(bar, 2) + late(), bass(m, .6, .75), .8, -.05)
    for bar, notes in REPLY.items():
        for k, m in enumerate(notes): put(x, bar * BAR + BEAT + k * BEAT / 2 + late(.006), pluck(m, .5, .8, .6), .4, .4)
    return loop_room(x, BANK, .20)

def press_hit(hard=1.0):
    """The big press closing: iron on paper on a wooden bed."""
    x = thud(120, 46, .7, .15) * 1.2
    lay(x, .001, iron(173 * rng.uniform(.99, 1.01), .6, .8), .26 * hard)
    lay(x, .003, wood(118, .3), .6)
    lay(x, .012, band(noise(int(SR * .07)), 300, 2600) * np.exp(-np.arange(int(SR * .07)) / (SR * .016)), .55)
    return x * hard
def press_feed(long=False):
    """The rollers pull in the next sheet."""
    d = .2 if long else .13
    x = paper(d, 1.4, 1400, 8000) * .55
    lay(x, .004, wood(410, .1, 1.8, .4), .28)
    lay(x, d * .55, iron(690, .09, .25), .07)
    return x
def press_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        if i < 32 or i % 2 == 0: put(x, at_beat(i, 0) + late(.004), press_hit(1 if i % 4 == 0 else .74), .62 if i < 32 else .46, 0)      # the press runs at half pace in the trio
        put(x, at_beat(i, 1) + late(.005), press_feed(), rng.uniform(.5, .62), .22)
        put(x, at_beat(i, 2) + late(.005), press_feed(True), rng.uniform(.6, .75), -.22)
        if i % 2: put(x, at_beat(i, 2.5) + late(.005), press_feed(), .34, .3)
        if i not in (15, 31, 63): put(x, at_beat(i, 0) + late(), tuba(low if low > 38 else low + 12, .36, 1), .62, -.25)
        if i in (3, 11, 19, 27, 43, 51): put(x, at_beat(i, 2), tuba(low - 3 if low > 43 else low + 9, .25, .7), .5, -.25)
    for bar, notes in ((15, (41, 40, 38, 36)), (31, (43, 40, 38, 40)), (63, (36, 38, 40, 40))):
        for k, m in enumerate(notes): put(x, bar * BAR + (k * .75) * BEAT, tuba(m + (12 if m < 38 else 0), .28, .85), .55, -.25)
    for i in range(7, 64, 8): put(x, at_beat(i, 2), modes(1.6, [(2093, 1, .5), (2093 * 2.71, .4, .2), (2093 * 5.1, .2, .08)]), .10, .4)      # the end-of-line bell
    return loop_room(x, BANK, .17)

def winds_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        reply = REPLY.get(i)
        put(x, i * BAR + .02 + late(), clarinet(LINE[i], BEAT * (1 if reply else 2.85), .8), .5, .35)
        if reply:
            for k, m in enumerate(reply): put(x, i * BAR + BEAT + k * BEAT / 2 + late(.005), clarinet(m, BEAT * .42, .9), .52, .35)
        up = [m + 24 for m in chord]
        order = (up[0], up[2], up[1], up[2], up[0] + 12, up[2])
        for k, m in enumerate(order):
            if i in REPLY and k > 1: continue
            put(x, i * BAR + k * BEAT / 2 + late(.006), celesta(m, 1.2, rng.uniform(.6, .9) * (1 if k % 2 == 0 else .7)), .26, -.42 + .1 * k)
    return loop_room(x, BANK, .30)

def snare(v=1.0, buzz=.12):
    n = int(SR * .24)
    x = modes(.24, [(188, .8, .045), (331, .5, .03)]) + band(noise(n), 1500, 9000) * np.exp(-np.arange(n) / (SR * buzz * .5)) * 1.1
    return x * v
def cymbal(d=2.6):
    n = int(SR * d)
    t = np.arange(n) / SR
    x = band(noise(n), 3500, 14000) * np.exp(-t / .55) + band(noise(n), 6500) * np.exp(-t / .2)
    for f in rng.uniform(2500, 9000, 14): x += .05 * np.sin(2 * np.pi * f * t) * np.exp(-t / .4)
    return x * .6
def full_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        for k, m in enumerate(chord): put(x, i * BAR + late(.012), strings(m + 12, BAR * .96, .8, 8.0 if i % 8 in (6, 7) else 0), .55, (-.6, .1, .6)[k])
        put(x, i * BAR + late(), thud(88, 52, .6, .2), .5, 0)
        for beat, v in ((0, .6), (1, .3), (1.5, .24), (2, .45)) + (((2.5, .3), (2.75, .36)) if i % 4 == 3 else ()):
            put(x, at_beat(i, beat) + late(.004), snare(v * rng.uniform(.85, 1.1)), .26, .12)
        if i % 8 == 0: put(x, i * BAR, cymbal(), .24, .3)
    for at, d, m, v in tune(range(BARS)):
        put(x, at + late(.008), strings(m - 12, d, 1.2 * v), .85, -.25)
        put(x, at + late(.004), celesta(m + 12, 1.4, v), .42, .25)
        put(x, at + late(.008), tuba(m - 24, d * .9, .6 * v), .30, .1)
    return loop_room(x, BANK, .30)

def clock_part():
    """For when he's nearly out: a clock, one held note the whole tune can lean on, and not much air."""
    x = blank()
    for i in range(BARS):
        held = {23: 1, 29: -1, 52: -2, 53: -2, 57: -2}.get(i, 0)              # the chords a C won't sit in
        put(x, i * BAR + late(.03), strings(84 + held, BAR * 1.05, .55), .5, .3)
        put(x, i * BAR + late(.03), strings(72 + held, BAR * 1.05, .5, 6.5), .45, -.3)
        put(x, i * BAR + late(.02), harmonium(36, BAR * 1.02, .8), .6, 0)
        for k in range(6):
            tick = wood(1480 if k % 2 == 0 else 1190, .07, 2.4, .7)
            lay(tick, .002, iron(3300, .05, .2), .3)
            put(x, i * BAR + k * BEAT / 2, tick, .62 if k % 2 == 0 else .4, .1)
    return loop_room(x, OFFICE, .35)

def roll_part():
    """A brushed drum roll with a bass drum breathing under it: a man is crossing an office on a tightrope.
    It isn't in step with anything on purpose, so it can start and stop on him and not on the bar."""
    x = np.zeros((2, int(SR * ROLL)))
    n = int(ROLL * 23)
    for k in range(n):                                           # two hands, never quite even
        v = (.72 if k % 2 else .58) * (1 + .22 * np.sin(2 * np.pi * k * 5 / n)) * rng.uniform(.85, 1.12)
        put(x, (k + rng.normal(0, .07)) * ROLL / n, snare(v, .07), .30, .12 if k % 2 else -.12)
    for k in range(10): put(x, k * ROLL / 10, thud(70, 44, .5, .16), .55 if k % 2 == 0 else .38, 0)
    x = np.stack([band(np.tile(c, 2), 45, 7500)[len(c):] for c in x])     # filtered twice round, so the join has no click
    return loop_room(x, OFFICE, .35)

def whistle_part(old, up):
    x = blank()
    line = [q for q in tune(range(BARS), up=up) if not any(a * BAR <= q[0] < b * BAR for a, b in LISTENS)]
    pad = 1.0                                                                           # a second of room each side, folded back in
    w = whistle([(a + pad, d, m, v) for a, d, m, v in line], LENGTH + 2 * pad, old, 21)
    w = np.stack([w * .74, w * .67])
    put(x, -pad, w, 1.0)
    return loop_room(x, BANK, .22 + .1 * old)

# --- Pieces on their own ------------------------------------------------------
def letter():
    """The same tune at a kitchen piano, slowly, by somebody who isn't very good. It belonged to them first."""
    beat, x = .70, np.zeros((2, int(SR * 41)))
    drag = lambda b: b + max(0, b - 42) ** 1.6 * .05                   # slows down at the end
    for i in range(16):
        low, chord = CHORDS[i]
        notes = (low + (12 if low < 40 else 0), chord[1], chord[2]) if i < 15 else (41, 57, 60)
        for k, m in enumerate(notes):
            if i == 15 and k == 0: continue
            put(x, drag(i * 3 + k) * beat + .4 + rng.normal(0, .014), piano(m, beat * 2.4, .36 + .06 * (k == 0)), .9, -.25)
        b = 0
        for beats, m in TUNE[i]:
            if m is not None and not (i == 15): put(x, drag(i * 3 + b) * beat + .415 + rng.normal(0, .012), piano(m, beats * beat * 1.05, .52 + .1 * (m > 80)), 1.0, .2)
            b += beats
    put(x, drag(45) * beat + .43, piano(89, 3, .35), .8, .3)
    return fade(one_room(x, OFFICE, .5)[:, :x.shape[1]], .001, 2.0)

def ending_held():
    """The band gets its big finish. Then somebody counts one, two, three, and the leap never comes."""
    x = np.zeros((2, int(SR * 23)))
    for i in range(8, 15):
        o = (i - 8) * BAR
        low, chord = CHORDS[i]
        put(x, o, press_hit(1), .55); put(x, o, tuba(low if low > 38 else low + 12, .5), .7, -.25); put(x, o, thud(88, 52, .7, .24), .5)
        last = i == 14
        for k, m in enumerate(chord):
            put(x, o, harmonium(m, BAR * (2.2 if last else .97), .8), .55, (-.3, 0, .3)[k])
            put(x, o, strings(m + 12, BAR * (2.2 if last else .97), .9), .7, (-.6, .1, .6)[k])
        if not last:
            for beat in (1, 2): put(x, o + beat * BEAT, press_feed(beat == 2), .6, .2); put(x, o + beat * BEAT, snare(.5), .24, .1)
    for at, d, m, v in tune(range(8, 15)):
        long = d if at < 6 * BAR - .01 else BAR * 2.2
        put(x, at, strings(m - 12, long, 1.2 * v), .9, -.2); put(x, at, celesta(m + 12, 1.8, v), .5, .2); put(x, at, strings(m, long, .8 * v), .6, .2)
    put(x, 6 * BAR, cymbal(3), .3, .2)
    end = 6 * BAR + BAR * 2.2 + 1.7
    put(x, end, press_hit(1.1), .75)
    for k in range(3): put(x, end + 1.7 + k * .62 + .05 * k * k, celesta(84, 2.4, .8 - .14 * k), .42, .1)
    return fade(one_room(x, BANK, .32)[:, :x.shape[1]], .001, 1.2)

def footstep(hard=1.0, outside=False):
    x = np.zeros(int(SR * .22))
    lay(x, 0, thud(150, 82, .12, .022), .7)
    lay(x, .001, wood(rng.uniform(240, 300), .09, 1.6, .9), .4)
    lay(x, rng.uniform(.045, .065), band(noise(int(SR * .045)), 500, 5200) * np.hanning(int(SR * .045)), .30)
    if outside: lay(x, .0, paper(.15, 1.5, 700, 6000), .55)
    return x * hard

def ending_free():
    """His tune, up a tone in his own key, with a kitchen piano and a few strings, walking away."""
    up, x = 2, np.zeros((2, int(SR * 25)))
    beat = .54
    for i in range(8, 16):
        o = (i - 8) * 3 * beat + .2
        low, chord = CHORDS[i] if i < 15 else (41, (57, 60, 65))
        put(x, o, bass(low + up, 1.4, .9), .8); put(x, o, piano(low + 12 + up, 1.4, .5), .7, -.2)
        for k, m in enumerate(chord):
            for q in (1, 2): put(x, o + q * beat + .008 * k, piano(m + up, .7, .4), .6, -.1 + .15 * k)
            put(x, o, strings(m + 12 + up, 3 * beat * (1 if i < 15 else 1.6), .7), .5, (-.5, .1, .5)[k])
    line = tune(range(8, 15), beat, 12 + up, .2)
    line[-1] = (line[-1][0], beat * 5, line[-1][2], .9)
    end = line[-1][0] + beat * 6.5
    line += [(end + k * beat * .9, beat * .5, 84 + up, .55 - .08 * k) for k in range(3)] + [(end + 3 * beat * .9, beat * 3, 93 + up, .5)]
    w = whistle(line, 25, .25, 5)
    put(x, 0, w, .55, 0)
    for k in range(26): put(x, .3 + k * beat * 1.5 / 2 * 1.02 + rng.normal(0, .012), footstep(max(.05, 1 - k / 27), True), .30, -.2 + k * .03)
    return fade(one_room(x, OFFICE, .30)[:, :x.shape[1]], .001, 1.5)

PARTS = {
    "harmonium": harmonium_part, "pizzicato": pizzicato_part, "press": press_part, "winds": winds_part, "full": full_part, "clock": clock_part, "roll": roll_part,
    "whistle_young": lambda: whistle_part(0.0, 12), "whistle_middle": lambda: whistle_part(.45, 12), "whistle_old": lambda: whistle_part(1.0, 0),
    "letter": letter, "ending_held": ending_held, "ending_free": ending_free,
}
