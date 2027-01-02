"""The parcels: a cardboard box in the middle of somebody's working day, and what's in it.

The waltz counts three and then leaps. A parcel is the count without the leap: one reed chord that
wants to go home, held for as long as he's making up his mind. If he buys it, it goes home. If he
doesn't, it sinks. Everything else here is the thing itself: cardboard, tape, china, tin, wool."""
import numpy as np
from audio_kit import *
from audio_score import footstep, TUNE
from audio_effects import sound, room, big, buf, swish, lips

def cardboard(f=150, dur=.28, hard=1.0):
    """A box takes a knock. Corrugated board has no ring in it at all: a hollow thump, and the flutes give."""
    x = buf(dur)
    lay(x, 0, thud(f * 1.35, f * .8, dur, .045), 1.0)
    for lo, hi, d, g in ((160, 420, .035, 1.3), (420, 1300, .016, .9), (1300, 3600, .007, .35 * hard)):
        n = int(SR * min(dur, d * 6))
        lay(x, 0, band(noise(n), lo, hi) * np.exp(-np.arange(n) / (SR * d)), g)
    return x
def drag(d, rough=1.0):
    """Cardboard pushed over a hard floor: one long shush with a judder in it."""
    n = int(SR * d)
    t = np.arange(n) / SR
    judder = 1 + .55 * rough * np.sin(2 * np.pi * np.cumsum(23 + 9 * wander(n, 7)) / SR)
    return band(noise(n) * judder, 260, 2100) * ramp(t, .03) * ramp(t[::-1], .09)
def tape(d, lo=900, hi=3400):
    """Brown tape coming off. It lets go a tooth at a time, and the note climbs as the strip gets longer."""
    n = int(SR * d)
    t = np.arange(n) / n
    teeth = np.cumsum(190 + 330 * t ** 1.4 + 40 * wander(n, 16)) / SR
    grip = np.maximum(0, 1 - 5 * (teeth % 1)) ** 1.5
    x = band(noise(n) * (.12 + grip), lo, 9500) + .8 * band(noise(n) * grip, hi * .5, hi)
    return x * ramp(t * d, .012) * ramp(t[::-1] * d, .02) * (.65 + .5 * t)
def china(f, dur=.3, d=1.0):
    return modes(dur, [(f, 1, .05 * d), (f * 1.83, .7, .035 * d), (f * 2.71, .5, .05 * d), (f * 4.2, .3, .02 * d), (f * 6.1, .18, .012 * d)])
def pat(f=170):
    """A flat hand on a jacket pocket."""
    n = int(SR * .07)
    x = buf(.12)
    lay(x, 0, band(noise(n), 90, 900) * np.exp(-np.arange(n) / (SR * .013)), 1.3); lay(x, 0, thud(f, 90, .08, .02), .6)
    return x

# --- The box -------------------------------------------------------------------
@sound("parcel", 1, .62)
def parcel(i):
    """His foot finds it. He takes a breath, and doesn't let it out."""
    x = buf(.95)
    lay(x, 0, cardboard(138, .3), 1.25); lay(x, .012, footstep(.8), .4)
    lay(x, .115, cardboard(190, .2, .6), .38)
    n = int(SR * .42)
    t = np.arange(n) / n
    breath = band(noise(n), 700, 2400) + .5 * band(noise(n), 2400, 6500)
    lay(x, .26, breath * t ** 1.7 * ramp((1 - t) * .42, .025), .5)
    return room(x, .32, .2)
@sound("pencil", 4, .34)
def pencil(i):
    """The point of it comes down on the card, by one answer and then by the other."""
    x = buf(.12)
    n = int(SR * .012)
    lay(x, 0, band(noise(n), 1700 + 250 * i, 6500) * np.exp(-np.arange(n) / (SR * .0022)), 1.0)
    lay(x, .0005, wood(1480 + 130 * i, .05, 2), .5); lay(x, .001, thud(310, 210, .04, .010), .5)
    return room(x, .12, .12)
@sound("pencil_tick", 3, .5)
def pencil_tick(i):
    """A short stroke down, a long one up, and that's that."""
    x = buf(.42)
    for at, d, g in ((0, .055, .7), (.075 + .006 * i, .135, 1.0)):
        n = int(SR * d)
        t = np.arange(n) / n
        grain = np.maximum(0, .35 + .8 * wander(n, 900))                                          # the tooth of the card
        lay(x, at, band(noise(n) * grain, 1300, 7200) * np.sin(np.pi * t ** .8) ** .7, g)
        lay(x, at, thud(260, 180, .03, .008), .25 * g)
    return room(x, .15, .12)
@sound("parcel_open", 1, .62)
def parcel_open(i):
    """Two coins down, the tape comes off, the flaps jump, and the chord goes home."""
    x = buf(1.75)
    for at, f in ((0, 3492), (.06, 3920)): lay(x, at, coin_ring(f, .22, .8), .42); lay(x, at, wood(420, .06, 2), .2)
    lay(x, .12, tape(.055, 700, 2400), .8); lay(x, .19, tape(.25), 1.0)                              # a pull, a better grip, and off
    lay(x, .45, cardboard(230, .16, 1.4), .85); lay(x, .53, cardboard(262, .16, 1.4), .6)
    for m, g in ((53, .55), (60, .45), (65, .5), (69, .5)): lay(x, .46, pluck(m, .9), g)
    lay(x, .46, celesta(93, 1.2, .8), .62); lay(x, .46, celesta(81, 1.2, .8), .4)                  # the leap
    return room(x, .38, .4)
@sound("parcel_leave", 1, .42)
def parcel_leave(i):
    """He puts his shoe to it and moves it out of the way."""
    x = buf(1.25)
    lay(x, 0, footstep(.9), .35); lay(x, .02, cardboard(150, .2, .5), .5)
    lay(x, .06, drag(.42), .95); lay(x, .46, cardboard(118, .26, .7), .8)
    lay(x, .05, pluck(60, .5, .9, .4), .5); lay(x, .44, pluck(57, .8, .9, .35), .55)               # it sinks
    return room(x, .34, .25)
@sound("parcel_short", 1, .5)
def parcel_short(i):
    """One pocket, the other pocket."""
    x = buf(1.15)
    lay(x, 0, pat(180), 1.0); lay(x, .17, pat(150), 1.0); lay(x, .30, pat(165), .55)
    lay(x, .02, band(noise(int(SR * .32)), 1400, 5200) * np.hanning(int(SR * .32)), .10)
    lay(x, .42, lips([(.02, .15, 84, .7), (.19, .34, 80, .8)], .65, .25, 71), .75)
    return room(x, .38, .2)
@sound("parcel_works", 1, .36)
def parcel_works(i):
    """Something he bought was worth it. Small, because he isn't used to it."""
    x = buf(1.0)
    lay(x, 0, cardboard(240, .12, .8), .4)
    for at, m, g in ((.02, 84, .6), (.12, 89, .75), (.22, 93, .9)): lay(x, at, celesta(m, .9, .8), g); lay(x, at, pluck(m - 24, .4), .4)
    return room(x, .36, .3)

# --- What's inside -------------------------------------------------------------
@sound("box_wrap", 5, .55)
def box_wrap(i):
    """One bubble."""
    x = buf(.16)
    t = T(.045)
    f = (620, 700, 560, 760, 660)[i]
    lay(x, .002, np.sin(2 * np.pi * np.cumsum(f + f * 1.5 * (t / .045) ** .6) / SR) * np.exp(-t / .008), 1.0)
    lay(x, 0, band(noise(int(SR * .006)), 1100, 9000) * np.linspace(1, 0, int(SR * .006)) ** 2, 1.7)
    lay(x, .012, paper(.09, .7, 2600, 9500), .16)
    return room(x, .2, .08)
@sound("box_hat", 1, .5)
def box_hat(i):
    """Felt, two taps on the crown, and somebody on the door says good morning, sir."""
    x = buf(1.35)
    lay(x, 0, swish(.13, 250, 1800), .55)
    for at, f, g in ((.12, 210, 1.1), (.30, 300, .75), (.40, 300, .6)):
        n = int(SR * .05)
        lay(x, at, thud(f, f * .6, .09, .022), g); lay(x, at, band(noise(n), 200, 1500) * np.exp(-np.arange(n) / (SR * .009)), .5 * g)
    for at, m, d in ((.56, 72, .11), (.68, 72, .11), (.80, 77, .34)): lay(x, at, clarinet(m, d, .8), .5)
    return room(x, .4, .3)
@sound("box_heater", 1, .88)
def box_heater(i):
    """Click. It hums, it glows, and every machine on the floor goes quiet."""
    x = buf(2.9)
    lay(x, 0, iron(1500, .06, .2), .5); lay(x, 0, wood(640, .07, 2), .7)
    n = int(SR * .62)
    t = np.arange(n) / SR
    hum = sum(np.sin(2 * np.pi * 50 * k * t + k) / k ** .7 for k in (1, 2, 3, 4, 6, 8, 11))
    lay(x, .06, (hum + band(noise(n), 2500, 7000) * 1.1) * (t / .62) ** 1.6, .26)
    at = .69
    lay(x, at, thud(210, 52, .6, .11), 1.5); lay(x, at, band(noise(int(SR * .09)), 300, 8500) * np.linspace(1, 0, int(SR * .09)) ** 3, 1.9)
    for k in range(9): lay(x, at + .02 + rng.exponential(.06), band(noise(140), 2500, 10000) * np.linspace(1, 0, 140), rng.uniform(.3, .9))
    lay(x, at + .05, iron(262, .6, .8), .3)
    m = int(SR * 1.5)
    u = np.arange(m) / m
    f = 236 * (1 - u) ** 1.25 + 21                                                                  # everything winds down
    ph = 2 * np.pi * np.cumsum(f) / SR
    lay(x, at + .14, band(np.tanh(2.2 * np.sin(ph)) + .5 * np.sin(2.01 * ph), 60, 1900) * (1 - u) ** 1.1 * ramp(u * 1.5, .05), .30)
    ticks = .14 + 1.35 * np.linspace(0, 1, 13) ** 1.7
    for k, a in enumerate(ticks): lay(x, at + a, ratchet([0], 1150 - 50 * k, .006), .30 * (1 - k / 17))
    return np.tanh(room(x, .34, .3) * .95)
@sound("lights_back", 1, .42)
def lights_back(i):
    """Somebody's found the fuse box. The switch goes over, and the tubes think about it one at a time."""
    x = buf(2.3)
    lay(x, 0, iron(310, .25, .7), .7); lay(x, 0, thud(140, 70, .2, .05), 1.1); lay(x, .012, wood(520, .09, 2), .6)
    for k, at in enumerate((.20, .27, .46, .62, .66, .97)):                                        # a strike, a flicker, and then it holds
        d = (.03, .05, .04, .03, .07, .05)[k]
        n = int(SR * d)
        t = np.arange(n) / SR
        buzz = np.sign(np.sin(2 * np.pi * 100 * t)) * .5 + noise(n) * .5
        lay(x, at, band(buzz, 500, 6500) * np.linspace(1, 0, n) ** .5, .34)
        lay(x, at, china(2350 + 310 * ((k * 2) % 5), .22, .8), .30)
    n = int(SR * 1.6)
    t = np.arange(n) / SR
    hum = sum(np.sin(2 * np.pi * 100 * k * t + k) / k for k in (1, 2, 3, 5))
    lay(x, .62, hum * np.clip(t / .5, 0, 1) * np.clip((1.6 - t) / .8, 0, 1), .07)                   # and under it, the room again
    return np.tanh(room(x, .34, .3) * 2.6)
@sound("box_cutout", 3, .6)
def box_cutout(i):
    """It takes one for him, and wobbles on its little stand."""
    x = buf(.75)
    lay(x, 0, cardboard((205, 185, 225)[i], .16, 1.8), 1.3)
    n = int(SR * .5)
    t = np.arange(n) / SR
    wob = np.maximum(0, np.sin(2 * np.pi * np.cumsum(19 - 13 * t / .5) / SR)) ** 2.5 * np.exp(-t / .17)
    lay(x, .04, band(noise(n), 130, 900) * wob, 1.1); lay(x, .04, band(noise(n), 900, 2600) * wob, .35)
    return room(x, .28, .15)
@sound("box_pig", 1, .55)
def box_pig(i):
    """Half of what he's got, through a slot in a pig."""
    x = buf(1.05)
    for k, at in enumerate((0, .10, .18, .25, .31, .36, .42)):
        lay(x, at, china(1180 * rng.uniform(.96, 1.05), .22), .55); lay(x, at + .004, coin_ring(rng.uniform(3000, 3900), .14, .6), .26)
        lay(x, at + .05, china(760 * rng.uniform(.95, 1.05), .16, .7), .3)
    lay(x, .56, wood(310, .1, 1.6), .7); lay(x, .56, china(600, .3), .35)                          # down on the floor
    return room(x, .3, .2)
@sound("box_pig_smash", 1, .8)
def box_pig_smash(i):
    """Sorry, pig."""
    x = buf(1.7)
    lay(x, 0, thud(230, 90, .2, .035), 1.1); lay(x, 0, band(noise(int(SR * .035)), 900, 9500) * np.linspace(1, 0, int(SR * .035)) ** 2, 1.5)
    for k in range(7): lay(x, rng.uniform(0, .012), china(rng.uniform(900, 2600), .3, 1.3), .5)
    for at in rng.beta(1.1, 3.0, 40) * .8: lay(x, .02 + at, china(rng.uniform(2300, 6400), .12, .55), rng.uniform(.16, .5))
    for at in rng.beta(1.5, 2.2, 34) * 1.15: lay(x, .06 + at, coin_ring(rng.choice([2794, 3136, 3492, 3920, 4186]), .24, .8), rng.uniform(.25, .6))
    return room(x, .4, .3)
@sound("box_knit", 3, .4)
def box_knit(i):
    """Round, through, under, off."""
    x = buf(.72)
    for k in range(3):
        at = .2 * k + rng.uniform(0, .02)
        for d, f, g in ((0, 2050, .9), (.055, 2480, .7), (.10, 1830, .5)):
            lay(x, at + d, wood(f * rng.uniform(.97, 1.03), .05, 2.2, .4), g); lay(x, at + d, iron(f * 1.9, .04, .12), .14)
        lay(x, at + .06, swish(.09, 700, 2800), .10)
    return room(x, .25, .1)
@sound("box_cream", 1, .5)
def box_cream(i):
    """A tin lid, two turns. Behind him the clock on the wall takes its time over a tick, and then over another."""
    x = buf(2.5)
    for k in range(2):
        n = int(SR * .15)
        lay(x, .19 * k, band(noise(n), 2100, 6400) * np.hanning(n) ** .7 * (1 + .5 * np.sin(2 * np.pi * 41 * np.arange(n) / SR)), .55)
    lay(x, .40, iron(1320, .18, .5), .45); lay(x, .40, wood(780, .06, 2), .5)
    lay(x, .50, swish(.16, 300, 1500), .35)
    for k, at in enumerate((.72, .94, 1.24, 1.68)):
        lay(x, at, wood((880, 760)[k % 2] * (1 - .05 * k), .08, 1.8), .8 - .09 * k); lay(x, at, iron(1900 - 130 * k, .05, .15), .2)
    for m in (65, 72): lay(x, 1.68, celesta(m + 12, .8, .6), .22)
    return room(x, .38, .3)
@sound("box_phones", 1, .45)
def box_phones(i):
    """The plug goes in, and there it is: the Company's own waltz, half an inch tall, leaking out of both ears."""
    x = buf(3.3)
    lay(x, 0, iron(1700, .05, .2), .5); lay(x, .01, wood(900, .05, 2.4), .6); lay(x, .15, pat(240), .55); lay(x, .24, pat(220), .5)
    y = buf(3.2)
    beat, at = .19, 0.0
    for bar in range(4):
        b = 0
        for beats, m in TUNE[bar]:
            if m: lay(y, at + b * beat, clarinet(m + 12, beats * beat * .8, .9), .6); lay(y, at + b * beat, celesta(m + 12, .4, .8), .5)
            b += beats
        for k in (1, 2): lay(y, at + k * beat, band(noise(int(SR * .025)), 5000) * np.linspace(1, 0, int(SR * .025)) ** 2, .5)
        lay(y, at, pluck((65, 69, 62, 70)[bar], .25), .6)
        at += 3 * beat
    y = np.tanh(band(y, 1100, 5200) * 2.2)
    y *= np.clip((2.95 - np.arange(len(y)) / SR) / 1.0, 0, 1)
    lay(x, .34, y, .42)
    return room(x, .22, .15)
@sound("box_invoice", 3, .5)
def box_invoice(i):
    """A sheet off the pad, and one of theirs put down on top of it."""
    x = buf(.6)
    n = int(SR * .15)
    lay(x, 0, band(noise(n) * (.3 + np.maximum(0, np.sin(2 * np.pi * np.cumsum(np.linspace(150, 330, n)) / SR)) ** 4), 1300, 9000) * ramp(np.arange(n) / SR, .01), .95)
    lay(x, .145, wood(520, .05, 2.2), .4); lay(x, .20, coin_ring((3492, 3920, 4186)[i], .26, .8), .55); lay(x, .20, wood(430, .06, 2), .25)
    return room(x, .28, .15)

# --- While time is stopped ------------------------------------------------------
HOLD = 8.0                                  # seconds, joined end to end
def parcel_hold():
    """The chord before the chord he wants: C, and the two notes in it that can't stay where they are.
    Somebody keeps the bellows moving. Underneath, the clock that isn't ticking."""
    n = int(SR * HOLD)
    x = np.zeros((2, n))
    t = np.arange(n) / SR
    for m, g, pan in ((48, .55, 0), (64, .8, -.35), (70, .8, .35), (72, .5, 0)):
        f = np.round(note(m) * HOLD) / HOLD                                     # whole turns, so the join can't be heard
        for cents, h, side in ((-3, 1, -1), (3, .8, 1)):
            ff = np.round(f * 2 ** (cents / 1200) * HOLD) / HOLD
            y = np.zeros(n)
            for k in range(1, 22):
                if ff * k > 7000: break
                y += k ** -.85 * (1 + 1.2 * np.exp(-((ff * k - 950) / 480) ** 2)) / (1 + (ff * k / 3000) ** 3) * np.sin(2 * np.pi * ff * k * t + .7 * k + m)
            a = (np.clip(pan + .3 * side, -1, 1) + 1) * np.pi / 4
            x += .05 * g * h * np.stack([np.cos(a) * y, np.sin(a) * y])
    bellows = 1 + .16 * np.sin(2 * np.pi * t * 4 / HOLD) + .05 * np.sin(2 * np.pi * t * 9 / HOLD + 1)
    return loop_room(x * bellows, BANK, .25)
MUSIC = {"parcel_hold": parcel_hold}
