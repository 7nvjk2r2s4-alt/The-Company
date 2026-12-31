"""One player from each department, sitting in with the band while he's on their floor.

  archive    somebody typing in waltz time, with a card drawer
  servers    relays that hold the chord, four to every three beats, because nobody told them it's a waltz
  showroom   a vibraphone that would love to help you
  suite      two cellos behind a closed door
The Office has nobody extra. That's how you notice the others.
"""
from audio_score import *

buf = lambda d: np.zeros(int(SR * d))

def _key(hard=1.0):
    x = buf(.09)
    f = rng.uniform(.95, 1.05)
    lay(x, 0, wood(760 * f, .05, 2.2, 1.3), .55 * hard); lay(x, .001, iron(2350 * f, .05, .16), .5 * hard); lay(x, .012, wood(410 * f, .05, 2.4, .3), .3 * hard)
    return x

def archive_part():
    x = blank()
    # a bar's worth of typing: beats it lands on. Nobody types evenly, so there are six of these.
    words = [(0, .5, 1, 1.5, 2), (0, 1, 1.25, 1.5, 2), (.5, 1, 1.5, 2, 2.25, 2.5), (0, .5, .75, 1, 2, 2.5), (0, 1, 1.5, 2), (.5, .75, 1, 1.5, 2, 2.5)]
    order = [0, 1, 0, 3, 4, 2, 5, None]
    for i in range(BARS):
        w = order[i % 8]
        if w is None:                      # end of the line: the bell has rung, back goes the carriage
            zip_ = ratchet(np.cumsum(np.linspace(.034, .017, 17)), 1500, .005)
            put(x, at_beat(i, 0) + .02, zip_, .5, .1)
            put(x, at_beat(i, 1.25), wood(190, .2, 1.0), .9, .35); put(x, at_beat(i, 1.25), iron(560, .15, .3), .25, .35)
            continue
        if i % 16 == 12:                   # and once a page he gets up and shuts a drawer
            put(x, at_beat(i, 0), ratchet(np.cumsum(np.linspace(.03, .055, 8)), 700, .01), .4, -.5)
            put(x, at_beat(i, 1), wood(120, .3, .7), 1.3, -.5); put(x, at_beat(i, 1), iron(390, .2, .4), .3, -.5)
            continue
        for b in words[w]:
            put(x, i * BAR + b * BEAT + late(.011), _key(rng.uniform(.6, 1) * (1.15 if b == 0 else 1)), .8, -.35 + .2 * rng.uniform(-1, 1))
        if i % 8 == 6: put(x, at_beat(i, 2.5), modes(1.3, [(2793.8, 1, .4), (2793.8 * 2.7, .3, .15)]), .2, .1)
    return loop_room(x, OFFICE, .30)

def servers_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        up = [m + 24 for m in chord]
        for k in range(4):
            if (i * 4 + k) % 16 in (6, 13): continue                  # two of them are out of order
            m = up[(0, 2, 1, 2)[k]] if i % 2 == 0 else up[(1, 0, 2, 0)[k]]
            f = note(m)
            tine = modes(.5, [(f, 1, .11), (f * 2.01, .3, .05), (f * 5.9, .22, .02)], .0006)
            lay(tine, 0, wood(1900, .03, 3, .8), .22); lay(tine, .055, wood(1500, .03, 3, .6), .10)      # it closes, and lets go
            put(x, i * BAR + k * BAR / 4 + late(.002), tine, .55 * (1 if k == 0 else .72), (-.6, .2, .6, -.2)[k])
    return loop_room(x, OFFICE, .42)

def vibes(m, dur, vol=1.0):
    """Metal bars over tubes with a fan in them, turning a little too fast."""
    n = int(SR * (dur + .3))
    f = note(m)
    x = modes(dur + .3, [(f, 1, 1.1), (f * 3.98, .22, .22), (f * 9.6, .07, .05)], .0015)
    t = np.arange(len(x)) / SR
    x *= .72 + .28 * np.sin(2 * np.pi * 6.1 * t)
    return vol * .5 * x * ramp((dur + .3) - t, .28)

def showroom_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        up = sorted(m + 12 for m in chord)
        if i in REPLY:
            for k, m in enumerate(REPLY[i]): put(x, i * BAR + BEAT + k * BEAT / 2 + late(.006), vibes(m + 12, .5, .8), .5, .3)      # it always has something to add
            continue
        hits = ((0, 1.4), (1.5, 1.4)) if i % 2 == 0 else ((.5, 1.0), (1.5, .5), (2, .9))
        for b, d in hits:
            for k, m in enumerate(up): put(x, i * BAR + b * BEAT + k * .009 + late(.005), vibes(m, d * BEAT, rng.uniform(.6, .85)), .42, .1 + .15 * k)
        n = int(SR * .3)
        for b in (1, 2):                                                       # a brush going round and round
            put(x, i * BAR + (b - .12) * BEAT, band(noise(n), 2500, 9000) * np.hanning(n), .10 if b == 1 else .14, -.4)
    return loop_room(x, BANK, .28)

def suite_part():
    x = blank()
    for i, (low, chord) in enumerate(CHORDS):
        m = LINE[i] - 12
        put(x, i * BAR + .03 + late(.02), strings(m, BAR * .98, 1.0), .9, -.3)
        under = min(chord, key=lambda c: abs(c - 12 - (m - 7))) - 12
        if under == m: under = chord[0] - 12
        put(x, i * BAR + .05 + late(.02), strings(under, BAR * .98, .8), .7, .25)
        if i % 4 == 0: put(x, i * BAR, thud(74, 41, 1.0, .35), .6, 0)               # something heavy, put down gently
    x = np.stack([band(np.tile(c, 2), None, 1500)[len(c):] for c in x])            # through the door, twice round so the loop has no click
    return loop_room(x, BANK, .38)

DESKS = {"archive": archive_part, "servers": servers_part, "showroom": showroom_part, "suite": suite_part}
