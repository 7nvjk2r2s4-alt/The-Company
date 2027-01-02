"""One noise for the one big thing in each room, heard as he walks in and, from further off, while he
stands between two doors deciding. Each is what somebody in there is doing with it. And the Company's
hand, which points at the door it wants: it knocks, it snaps its fingers, or it tuts.
The peaks are set so that every room is as loud as the next on a laptop, which plays nothing under 200 Hz."""
import numpy as np
from audio_kit import *
from audio_effects import sound, room, big, buf, swish, scrape

def squeak(f0, f1, d, wet=.5):
    """Something rubbed until it sings: it sticks and slips so fast that the slipping is the note."""
    t = T(d)
    f = f0 + (f1 - f0) * np.sin(np.pi * t / d) ** .8
    ph = 2 * np.pi * np.cumsum(f * (1 + .012 * wander(len(t), 40))) / SR
    x = sum(k ** -1.1 * np.sin(k * ph + k) for k in range(1, 7))
    return (x * (1 - wet) + wet * band(noise(len(t)), f0 * .9, f1 * 3) * 2) * np.sin(np.pi * t / d) ** .6

@sound("thing_hatch", 1, .48)
def hatch(i):
    """The shutter goes up, and somebody puts your tea down."""
    x = buf(1.5)
    times = list(.02 + .46 * np.linspace(0, 1, 15) ** .8)
    lay(x, 0, ratchet(times, 1050, .009), .5); lay(x, 0, swish(.5, 250, 1600, .6), .35)
    lay(x, .50, iron(330, .3, .5), .6); lay(x, .50, wood(170, .15, 1.2), .8)
    for at, f, g in ((.84, 2250, .45), (.875, 2950, .3), (1.02, 2240, .16)): lay(x, at, modes(.3, [(f, 1, .05), (f * 1.71, .6, .03), (f * 2.9, .3, .015)]), g)
    lay(x, .84, wood(410, .08, 1.8), .5)
    return room(x, .4, .3)
@sound("thing_shut", 1, .57)
def shut(i):
    """The Help Desk. It was open when he looked through the door."""
    x = buf(1.4)
    times = list(.02 + .40 * np.linspace(0, 1, 14) ** 1.25)
    lay(x, 0, ratchet(times, 1000, .009), .45); lay(x, 0, swish(.44, 250, 1600, .6), .3)
    lay(x, .43, iron(247, .6, .9), .8); lay(x, .43, wood(140, .2, 1), .9); lay(x, .47, iron(330, .3, .5), .35)
    lay(x, .86, iron(1250, .06, .25), .4); lay(x, .865, wood(610, .05, 2), .5)
    return room(x, .4, .3)
@sound("thing_coats", 1, .29)
def coats(i):
    """A rail of wooden hangers, and he's brushed past it."""
    x = buf(1.3)
    lay(x, 0, swish(.35, 300, 1900), .3)
    at = .10
    for k in range(9):
        lay(x, at, wood(rng.uniform(820, 1350), .07, 1.5, .7), .9 * .86 ** k * rng.uniform(.6, 1)); lay(x, at + .004, iron(2600 * rng.uniform(.9, 1.1), .05, .15), .10)
        at += rng.uniform(.035, .09) * (1 + .12 * k)
    lay(x, .2, scrape(.3, 2400, 90), .05)
    return room(x, .3, .2)
@sound("thing_pigeonholes", 1, .41)
def pigeonholes(i):
    """Somebody sorting the post who's done it for thirty years. One doesn't fit."""
    x = buf(1.4)
    at = .01
    for k in range(6):
        n = int(SR * .045)
        lay(x, at, band(noise(n), 1100, 6500) * np.linspace(1, 0, n) ** 1.4, .8); lay(x, at + .038, wood(rng.choice([270, 310, 365]), .09, 1.5, 1.2), .75 * rng.uniform(.75, 1))
        at += (.13, .12, .14, .12, .30, .1)[k] * rng.uniform(.94, 1.06)
    lay(x, at - .08, paper(.16, 1.4, 1200, 7000), .45); lay(x, at + .09, wood(290, .1, 1.3, 1.2), .9)
    return room(x, .3, .2)
@sound("thing_lift", 1, .61)
def lift(i):
    """He's pressed the button. Far below, something heavy thinks about it, and gives up."""
    x = buf(2.1)
    lay(x, 0, iron(900, .06, .2), .5); lay(x, .01, wood(640, .05, 2), .5)
    t = T(1.25)
    f = 46 + 15 * np.sin(np.pi * np.clip(t / 1.25, 0, 1) ** .7)
    ph = 2 * np.pi * np.cumsum(f * (1 + .01 * wander(len(t), 14))) / SR
    motor = sum(k ** -.7 / (1 + (f * k / 420) ** 2) * np.sin(k * ph + k) for k in range(1, 18)) * np.sin(np.pi * t / 1.25) ** .5
    lay(x, .22, motor, .22); lay(x, .3, scrape(1.0, 380, 23), .55)
    lay(x, 1.42, iron(118, .7, 1.1), .9); lay(x, 1.42, thud(95, 52, .4, .09), 1.0)
    lay(x, 1.50, pluck(41, .8, 1, .5, .5), .22); lay(x, 1.66, iron(176, .4, .6), .25)
    return big(x, .45, .7)
@sound("thing_door", 1, .85)
def door(i):
    """Oak, and a lot of it. It shuts by itself, because it was made to."""
    x = buf(1.3)
    lay(x, 0, iron(760, .08, .3), .35); lay(x, .07, iron(540, .1, .3), .3)
    lay(x, .12, squeak(210, 290, .34, .25), .05)
    lay(x, .50, thud(120, 54, .5, .11), 1.1); lay(x, .50, wood(128, .25, .8, 1.4), 1.0); lay(x, .505, wood(212, .14, 1), .5)
    lay(x, .555, iron(640, .12, .35), .3)
    return big(x, .5, .6)
@sound("thing_boiler", 1, .39)
def boiler(i):
    """Air in the pipes: it knocks, somewhere else knocks back, and it lets a little go."""
    x = buf(1.9)
    for at, f, g in ((0, 233, 1), (.17, 236, .7), (.62, 311, .4), (.74, 309, .32), (1.0, 233, .55)):
        lay(x, at, iron(f, .5, .55), g * .8); lay(x, at, wood(f * .62, .1, 1.3), g * .6)
    n = int(SR * .75)
    lay(x, 1.05, band(noise(n), 2200, 8500) * np.linspace(0, 1, n) ** .25 * np.linspace(1, 0, n) ** 2.2, .5)
    return room(x, .5, .35)
@sound("thing_safe", 1, .53)
def safe(i):
    """Round one way, back the other, and eleven bolts at once."""
    x = buf(1.4)
    times = list(np.cumsum([.01] + [.034] * 7)) + list(.36 + np.cumsum([.05] * 5))
    lay(x, 0, ratchet(times, 2250, .0045), .42); lay(x, .78, iron(420, .2, .4), .5)
    for k in range(3): lay(x, .80 + .011 * k, iron((196, 262, 233)[k], .4, .6), .55)
    lay(x, .80, thud(130, 62, .35, .07), 1.1); lay(x, .97, iron(150, .4, .7), .22)
    return room(x, .45, .35)
@sound("thing_table", 1, .46)
def table(i):
    """A chair pulled out, and a pen laid down square to the paper. They're waiting for you."""
    x = buf(1.5)
    lay(x, 0, scrape(.42, 620, 48), .75); lay(x, .44, wood(190, .12, 1.3), .8)
    for at, f, g in ((.80, 1480, .5), (.835, 1620, .3), (.86, 1510, .16)): lay(x, at, wood(f, .05, 2), g)
    for k, at in enumerate((1.04, 1.13, 1.22, 1.31)): lay(x, at, wood((430, 400, 385, 350)[k], .05, 2.2, .8), .28 + .06 * k)
    return room(x, .42, .3)
@sound("thing_shh", 1, .215)
def shh(i):
    """The Reading Room. You know what this is."""
    n = int(SR * .62)
    t = np.arange(n) / SR
    x = buf(1.1)
    breath = ramp(t, .07) * ramp(t[::-1], .16) * (.8 + .2 * np.sin(np.pi * t / .62))
    lay(x, .0, (band(noise(n), 1900, 4300) + .5 * band(noise(n), 4300, 7800)) * breath, 1)
    lay(x, .74, paper(.3, .8, 900, 5500), .5)
    return big(x, .35, .5)
@sound("thing_reels", 1, .65)
def reels(i):
    """A spool getting up to speed, and the end of the tape going round and round."""
    x = buf(1.9)
    t = T(1.5)
    f = 60 + 210 * np.clip(t / .7, 0, 1) ** 1.6
    ph = 2 * np.pi * np.cumsum(f) / SR
    lay(x, .03, sum(k ** -1.3 * np.sin(k * ph) for k in range(1, 9)) * ramp(t, .1) * ramp(t[::-1], .5), .07)
    lay(x, .03, band(noise(len(t)), 900, 3800) * (.5 + .5 * np.sin(ph / 6)) * ramp(t, .25) * ramp(t[::-1], .5), .18)
    lay(x, 0, iron(980, .05, .2), .5); lay(x, .01, wood(560, .06, 2), .6)
    at, gap = .78, .105
    for k in range(9):
        m = int(SR * .02)
        lay(x, at, band(noise(m), 700, 6000) * np.linspace(1, 0, m) ** 2, .75 * .93 ** k); lay(x, at, wood(480, .03, 2.5), .25 * .93 ** k)
        at += gap; gap *= 1.07
    return room(x, .25, .15)
@sound("thing_fan", 1, .6)
def fan(i):
    """Four blades as long as he is. You feel it in your collar."""
    x = buf(2.0)
    t = T(1.9)
    rate = 7.4
    whump = np.maximum(0, np.sin(2 * np.pi * rate * t)) ** 2.2
    rise = ramp(t, .25) * ramp(t[::-1], .8)
    lay(x, 0, band(noise(len(t)), 90, 620) * (.18 + whump) * rise, 1.5); lay(x, 0, band(noise(len(t)), 1200, 3600) * (.1 + whump ** 2) * rise, .16)
    lay(x, 0, np.sin(2 * np.pi * 50 * t) * rise * (.6 + .4 * whump), .10)
    for k in range(6): lay(x, .10 + k * 2 / rate, iron(700, .05, .2), .07)
    return room(x, .3, .15)
@sound("thing_mainframe", 1, .41)
def mainframe(i):
    """A wall of relays having an idea. Then it prints the idea."""
    x = buf(1.6)
    times = np.sort(np.concatenate([rng.uniform(0, .25, 7), rng.normal(.45, .09, 22), rng.uniform(.6, .8, 6)]).clip(0, .85))
    lay(x, 0, ratchet(list(times), 1700, .004), .30)
    for at in (.02, .44, .47): lay(x, at, wood(240, .06, 2), .5)
    for k in range(7): lay(x, .98 + k * .055, wood(820 + 60 * (k % 3), .03, 2.4), .35); lay(x, .98 + k * .055, iron(2900, .03, .1), .08)
    lay(x, 1.40, ratchet(list(np.linspace(0, .07, 5)), 1200), .3)
    t = T(1.5)
    lay(x, 0, (np.sin(2 * np.pi * 100 * t) + .6 * np.sin(2 * np.pi * 200 * t + 1) + .25 * np.sin(2 * np.pi * 300 * t)) * ramp(t, .2) * ramp(t[::-1], .4), .035)
    return room(x, .3, .2)
@sound("thing_car", 1, .78)
def car(i):
    """The salesman shuts the door for you, so you can hear how it shuts."""
    x = buf(1.1)
    lay(x, 0, iron(1150, .05, .2), .35); lay(x, .03, swish(.28, 160, 900), .3)
    lay(x, .31, thud(104, 48, .5, .10), 1.3); lay(x, .31, wood(165, .14, 1.1, 1.6), .7); lay(x, .318, iron(520, .14, .3), .35)
    lay(x, .345, iron(1900, .05, .12), .12)
    for k in range(3): lay(x, .40 + .05 * k, iron(2400 + 300 * k, .06, .2), .05)
    return big(x, .35, .5)
@sound("thing_piano", 1, .195)
def grand(i):
    """One finger, and the one tune everybody in the building knows. Whoever it is has forgotten the end."""
    x = buf(2.6)
    for at, m, g in ((0, 69, .9), (.36, 67, .75), (.56, 65, .85), (1.02, 64, .6)): lay(x, at, piano(m + 12, .55, .55), g); lay(x, at, piano(m, .55, .5), .22 * g)
    return big(x, .4, .6)
@sound("thing_tank", 1, .245)
def tank(i):
    """The pump, and a fish with nothing to say."""
    x = buf(1.7)
    at = .02
    for k in range(15):
        f = rng.uniform(330, 980)
        d = rng.uniform(.03, .075)
        t = T(d * 3)
        lay(x, at, np.sin(2 * np.pi * np.cumsum(f * (1 + .55 * t / d)) / SR) * np.exp(-t / d) * ramp(t, .003), rng.uniform(.25, .8) * (330 / f) ** .3)
        at += rng.choice([.035, .05, .08, .17]) * rng.uniform(.8, 1.4)
    n = int(SR * 1.5)
    lay(x, 0, band(noise(n), 300, 1400) * ramp(np.arange(n) / SR, .2) * ramp(np.arange(n)[::-1] / SR, .5), .14)
    return room(x, .3, .2)
@sound("thing_statue", 1, .23)
def statue(i):
    """Somebody polishing The Founder. They do the whole of him every day."""
    x = buf(1.5)
    for at, a, b, d, g in ((0, 820, 1120, .15, .9), (.19, 760, 980, .13, .7), (.36, 850, 1190, .16, 1), (.56, 780, 1010, .13, .7), (1.0, 640, 1480, .26, .8)):
        lay(x, at, squeak(a, b, d, .45), g * .28); lay(x, at, swish(d, 900, 4200), .3)
    return big(x, .35, .5)

# --- The Company's hand ----------------------------------------------------------
@sound("mark", 2, .5)
def mark(i):
    """Two knuckles on the door it wants."""
    x = buf(.5)
    for k, at in enumerate((0, .135 + .012 * i)):
        f = (228, 246)[k] * (1, .97)[i]
        lay(x, at, wood(f, .16, 1.1, 1.3), (1, .85)[k]); lay(x, at, wood(f * 2.7, .05, 2), .3); lay(x, at, thud(150, 95, .08, .02), .5)
    return room(x, .5, .25)
@sound("mark_yes", 1, .8)
def mark_yes(i):
    """Fingers snapped. He's gone where he was pointed."""
    x = buf(.3)
    lay(x, 0, swish(.05, 1500, 6000), .10)
    n = int(SR * .02)
    lay(x, .045, band(noise(n), 1300, 3600) * np.exp(-np.arange(n) / (SR * .0035)), 2.2); lay(x, .045, modes(.09, [(1720, 1, .010), (2440, .6, .007), (980, .5, .009)]), .8)
    lay(x, .052, wood(420, .05, 2.2), .35)
    return room(x, .6, .2)
@sound("mark_no", 1, .68)
def mark_no(i):
    """Tut, tut."""
    x = buf(.6)
    for k, at in enumerate((0, .23)):
        n = int(SR * .03)
        c = band(noise(n), 1500, 4200) * np.exp(-np.arange(n) / (SR * .0045))
        lay(x, at, c, 1.5); lay(x, at + .002, modes(.07, [((1900, 1720)[k], 1, .011), ((3100, 2850)[k], .5, .006), (760, .5, .010)]), .55)
    return room(x, .35, .15)

# --- Bea, who cleans floor 2 ------------------------------------------------------
def drip(f, d, up=.55):
    """A drop of water, which is really the bubble it leaves."""
    t = T(d * 3.2)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + up * t / d)) / SR) * np.exp(-t / d) * ramp(t, .002)
def board(x, at, g=1):
    """Two sheets of yellow plastic, opened out and stood up."""
    lay(x, at, squeak(980, 1240, .09, .5), .10 * g)
    for k, (dt, f) in enumerate(((.10, 395), (.155, 340), (.20, 372))):
        lay(x, at + dt, modes(.12, [(f, 1, .022), (f * 2.13, .7, .014), (f * 3.9, .5, .008), (f * 6.1, .3, .004)]), (1, .8, .3)[k] * g)
        lay(x, at + dt, clap(.012, 900, 4200), (.5, .4, .15)[k] * g)
def clap(d, lo, hi):
    n = int(SR * d * 4)
    return band(noise(n), lo, hi) * np.exp(-np.arange(n) / (SR * d * .4)) * 2
@sound("bea", 1, .5)
def bea(i):
    """She wrings the mop out into the bucket, and stands her sign up where he can see it."""
    x = buf(2.2)
    lay(x, .02, squeak(310, 455, .34, .35), .22)
    n = int(SR * .62)
    t = np.arange(n) / SR
    pour = band(noise(n), 500, 3800) * ramp(t, .10) * np.exp(-np.maximum(0, t - .22) / .13)
    lay(x, .12, pour * (1 + .6 * wander(n, 24)), .55)
    at = .16
    for k in range(26):
        f = rng.uniform(430, 1500)
        lay(x, at, drip(f, rng.uniform(.014, .04)), rng.uniform(.25, .6) * (1 if at < .6 else .7))
        at += .018 * (1 + (k / 9) ** 2.1) * rng.uniform(.6, 1.5)
        if at > 1.15: break
    lay(x, .50, iron(520, .16, .4), .10)
    board(x, 1.22)
    return room(x, .45, .3)
@sound("bea_board", 1, .42)
def bea_board(i):
    """The sign, picked up and put down again next door."""
    x = buf(.5)
    board(x, 0)
    return room(x, .45, .25)
